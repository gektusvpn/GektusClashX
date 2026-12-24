// Standalone CI tool. Build it before the signing step, without the release key.
package main

import (
	"crypto/ed25519"
	"encoding/base64"
	"errors"
	"fmt"
	"io"
	"os"
	"strings"
)

func run(args []string, input io.Reader) error {
	if len(args) != 3 {
		return errors.New("expected sign PUBLIC_KEY FILE or verify PUBLIC_KEY SIGNATURE")
	}
	raw, err := base64.StdEncoding.Strict().DecodeString(args[1])
	if err != nil || len(raw) != ed25519.PublicKeySize {
		return errors.New("invalid SUPublicEDKey")
	}
	public := ed25519.PublicKey(raw)
	switch args[0] {
	case "verify":
		// Only the public key and signed content are needed for existing feeds.
		sig, err := base64.StdEncoding.Strict().DecodeString(args[2])
		if err != nil || len(sig) != ed25519.SignatureSize {
			return errors.New("invalid Sparkle signature encoding")
		}
		content, err := io.ReadAll(input)
		if err != nil {
			return err
		}
		if !ed25519.Verify(public, content, sig) {
			return errors.New("Sparkle signature verification failed")
		}
	case "sign":
		// Keep the seed out of command arguments, logs and files.
		encoded, err := io.ReadAll(input)
		if err != nil {
			return err
		}
		seed, err := base64.StdEncoding.Strict().DecodeString(strings.TrimSpace(string(encoded)))
		if err != nil || len(seed) != ed25519.SeedSize {
			return errors.New("expected a base64-encoded 32-byte Sparkle seed")
		}
		key := ed25519.NewKeyFromSeed(seed)
		if !public.Equal(key.Public()) {
			return errors.New("SPARKLE_PRIVATE_KEY does not match SUPublicEDKey")
		}
		content, err := os.ReadFile(args[2])
		if err != nil {
			return err
		}
		if len(content) == 0 {
			return errors.New("refusing to sign an empty file")
		}
		sig := ed25519.Sign(key, content)
		if !ed25519.Verify(public, content, sig) {
			return errors.New("new Sparkle signature verification failed")
		}
		fmt.Println(base64.StdEncoding.EncodeToString(sig))
	default:
		return errors.New("unknown Sparkle operation")
	}
	return nil
}

func main() {
	if err := run(os.Args[1:], os.Stdin); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
