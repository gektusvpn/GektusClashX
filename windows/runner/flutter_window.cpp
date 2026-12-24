#include "flutter_window.h"
#include "startup_log.h"

#include <algorithm>
#include <optional>
#include <shellapi.h>

#include "flutter/generated_plugin_registrant.h"

namespace {
// tray_manager 0.5.2 uses this icon ID and callback on the root window.
// Reuse the icon with NIM_MODIFY; never create or remove a second tray icon.
constexpr UINT kTrayIcon = 1;
constexpr UINT kTrayCallback = WM_USER + 1;
using Value = flutter::EncodableValue;

template <size_t N>
void CopyText(wchar_t (&buffer)[N], const std::string& text) {
  const int size = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
                                       text.c_str(), -1, nullptr, 0);
  if (size <= 1) return;
  std::wstring wide(static_cast<size_t>(size), 0);
  MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, text.c_str(), -1,
                      wide.data(), size);
  size_t length = std::min(N - 1, wide.size() - 1);
  if (length && IS_HIGH_SURROGATE(wide[length - 1])) --length;
  wide.copy(buffer, length);
  buffer[length] = 0;
}
}  // namespace

void FlutterWindow::RegisterNotices() {
  notices_ = std::make_unique<flutter::MethodChannel<Value>>(
      flutter_controller_->engine()->messenger(),
      "com.gektus.clashx/desktop-notices",
      &flutter::StandardMethodCodec::GetInstance());
  notices_->SetMethodCallHandler(
      [this](const flutter::MethodCall<Value>& call,
             std::unique_ptr<flutter::MethodResult<Value>> result) {
        NOTIFYICONDATAW data{};
        data.cbSize = sizeof(data);
        data.hWnd = GetHandle();
        data.uID = kTrayIcon;
        data.uFlags = NIF_INFO;
        if (call.method_name() == "show") {
          const auto& args = std::get<flutter::EncodableMap>(*call.arguments());
          CopyText(data.szInfoTitle, std::get<std::string>(args.at(Value("title"))));
          CopyText(data.szInfo, std::get<std::string>(args.at(Value("body"))));
          data.dwInfoFlags = NIIF_INFO | NIIF_RESPECT_QUIET_TIME;
          notice_target_ = std::get<std::string>(args.at(Value("target")));
        } else if (call.method_name() == "cancel") {
          notice_target_.clear();
        } else {
          result->NotImplemented();
          return;
        }
        if (!Shell_NotifyIconW(NIM_MODIFY, &data)) notice_target_.clear();
        result->Success();
      });
}

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  StartupLog("Flutter controller create");
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  RegisterNotices();
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    StartupLog("first native Flutter frame");
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (notices_) {
    notices_->SetMethodCallHandler(nullptr);
    notices_.reset();
  }
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // tray_manager consumes unrecognised events from this callback.
  if (message == kTrayCallback && wparam == kTrayIcon &&
      lparam == NIN_BALLOONUSERCLICK && notices_ && !notice_target_.empty()) {
    notices_->InvokeMethod("tap", std::make_unique<Value>(notice_target_));
    notice_target_.clear();
    return 0;
  }
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
