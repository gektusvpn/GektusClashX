// prepare.go builds an isolated Go workspace from the pinned modules and patches.
// Run from core: go run ./deppatches
package main

import (
	"bytes"
	"crypto/sha256"
	"encoding/json"
	"fmt"
	"io/fs"
	"os"
	"os/exec"
	"path/filepath"
	"strings"

	"golang.org/x/mod/sumdb/dirhash"
)

type dependency struct {
	path, version, sum string
	extraPatches       []string
}

var pinned = []dependency{
	{"github.com/metacubex/mihomo", "v1.19.34", "h1:+nkzw4xRehvk2ldLHMelXszd0ES1ysE/ArL92KPfQno=", []string{
		"mihomo-v1.19.34-held-picks.patch",
		"mihomo-v1.19.34-provider-picks.patch",
		"mihomo-v1.19.34-geo-update.patch",
		"mihomo-v1.19.34-mrs.patch",
		"mihomo-v1.19.34-profile-preparation.patch",
		"mihomo-v1.19.34-setup-recovery.patch",
		"mihomo-v1.19.34-selection.patch",
		"mihomo-v1.19.34-selection-dns.patch",
		"mihomo-v1.19.34-initial-listeners.patch",
		"mihomo-v1.19.34-listener-readiness.patch",
		"mihomo-v1.19.34-unified-delay.patch",
		"mihomo-v1.19.34-routing.patch",
		"mihomo-v1.19.34-tfo.patch",
	}},
	{"github.com/metacubex/sing-tun", "v0.4.29", "h1:KIULEuW0iFXxLegOgrW8orq5Sx4TCBBhwo6j8+CIFBs=", nil},
	{"github.com/oschwald/maxminddb-golang", "v1.12.0", "h1:9FnTOD0YOhP7DGxGsq4glzpGy5+w7pq50AS6wALUMYs=", nil},
}

func main() {
	output, err := prepare()
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	fmt.Println(output)
}

func prepare() (string, error) {
	dir, err := os.MkdirTemp("", "gektus-go-work-")
	if err != nil {
		return "", err
	}
	keep := false
	defer func() {
		if !keep {
			_ = os.RemoveAll(dir)
		}
	}()

	core, err := os.Getwd()
	if err != nil {
		return "", err
	}
	output := filepath.Join(dir, "go.work")
	if err := goWork(dir, "init", core); err != nil {
		return "", err
	}
	var manifest strings.Builder
	for _, dep := range pinned {
		if err := prepareDependency(dir, dep, &manifest); err != nil {
			return "", fmt.Errorf("%s: %w", dep.path, err)
		}
	}
	if err := os.WriteFile(filepath.Join(dir, "patch-manifest.txt"), []byte(manifest.String()), 0600); err != nil {
		return "", err
	}
	keep = true
	return output, nil
}

func prepareDependency(dir string, dep dependency, manifest *strings.Builder) error {
	var selected struct {
		Version string
		Replace *json.RawMessage
	}
	if err := moduleJSON(&selected, "list", "-m", "-json", dep.path); err != nil {
		return err
	}
	if selected.Version != dep.version || selected.Replace != nil {
		return fmt.Errorf("patch requires unmodified upstream %s, selected %s", dep.version, selected.Version)
	}

	var module struct{ Dir, Sum string }
	if err := moduleJSON(&module, "mod", "download", "-json", dep.path+"@"+dep.version); err != nil {
		return err
	}
	if !filepath.IsAbs(module.Dir) || module.Sum != dep.sum {
		return fmt.Errorf("unexpected module checksum or directory")
	}

	sum, err := dirhash.HashDir(module.Dir, dep.path+"@"+dep.version, dirhash.Hash1)
	if err != nil {
		return err
	}
	if sum != dep.sum {
		return fmt.Errorf("cached module contents do not match pinned checksum")
	}
	fmt.Fprintf(manifest, "%s %s %s\n", dep.path, dep.version, sum)
	name := filepath.Base(dep.path)
	destination := filepath.Join(dir, name)
	if err := copyModule(module.Dir, destination); err != nil {
		return err
	}

	for _, patchName := range append([]string{name + "-" + dep.version + ".patch"}, dep.extraPatches...) {
		patch, err := os.ReadFile(filepath.Join("deppatches", patchName))
		if err != nil {
			return err
		}
		if err := applyPatch(dir, destination, patch); err != nil {
			return fmt.Errorf("%s: %w", patchName, err)
		}
		fmt.Fprintf(manifest, "  %x  %s\n", sha256.Sum256(patch), patchName)
	}
	return goWork(dir, "edit", "-replace="+dep.path+"@"+dep.version+"="+destination, "go.work")
}

func applyPatch(workspace, destination string, patch []byte) error {
	// Work on the copied files. Stop Git discovering the checkout when TMPDIR
	// resides inside it. No files in the selected module directory are edited.
	apply := exec.Command("git", "apply", "--whitespace=nowarn", "-")
	apply.Dir = destination
	apply.Env = append(os.Environ(), "GIT_CEILING_DIRECTORIES="+workspace)
	apply.Stdin = bytes.NewReader(patch)
	if output, err := apply.CombinedOutput(); err != nil {
		return fmt.Errorf("git apply: %w: %s", err, output)
	}
	return nil
}

func copyModule(source, destination string) error {
	return filepath.WalkDir(source, func(path string, entry fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		relative, err := filepath.Rel(source, path)
		if err != nil {
			return err
		}
		target := filepath.Join(destination, relative)
		if entry.IsDir() {
			return os.MkdirAll(target, 0700)
		}
		data, err := os.ReadFile(path)
		if err != nil {
			return err
		}
		return os.WriteFile(target, data, 0600)
	})
}

func goWork(dir string, args ...string) error {
	cmd := exec.Command("go", append([]string{"work"}, args...)...)
	cmd.Dir = dir
	cmd.Env = append(os.Environ(), "GOWORK=off")
	if output, err := cmd.CombinedOutput(); err != nil {
		return fmt.Errorf("go work %s: %w: %s", args[0], err, output)
	}
	return nil
}

func moduleJSON(target any, args ...string) error {
	goCommand := exec.Command("go", args...)
	goCommand.Env = append(os.Environ(), "GOWORK=off")
	var stderr bytes.Buffer
	goCommand.Stderr = &stderr
	data, err := goCommand.Output()
	if err != nil {
		return fmt.Errorf("go %s: %w: %s", strings.Join(args, " "), err, stderr.String())
	}
	return json.Unmarshal(data, target)
}
