#include "flutter_window.h"

#include <flutter/standard_method_codec.h>

#include <optional>
#include <thread>
#include <utility>

#include "flutter/generated_plugin_registrant.h"
#include "screen_grabber.h"
#include "utils.h"

namespace {

// Posted to the window by the thread that took a picture, so that the answer
// is given on the thread the Flutter engine expects it on.
constexpr UINT kGrabDoneMessage = WM_APP + 0x41;

struct GrabAnswer {
  ScreenFrame frame;
  std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result;
};

int IntArgument(const flutter::EncodableValue* arguments, const char* name,
                int fallback) {
  if (!arguments) {
    return fallback;
  }
  const auto* map = std::get_if<flutter::EncodableMap>(arguments);
  if (!map) {
    return fallback;
  }
  const auto found = map->find(flutter::EncodableValue(name));
  if (found == map->end()) {
    return fallback;
  }
  const auto* value = std::get_if<int32_t>(&found->second);
  return value ? *value : fallback;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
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

  capture_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "device_auditor/desktop",
          &flutter::StandardMethodCodec::GetInstance());
  capture_channel_->SetMethodCallHandler(
      [this](const auto& call, auto result) {
        HandleCaptureCall(call, std::move(result));
      });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::HandleCaptureCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  if (call.method_name() == "available") {
    result->Success(flutter::EncodableValue(true));
    return;
  }
  if (call.method_name() == "setCapturing") {
    bool capturing = false;
    if (const auto* arguments = call.arguments()) {
      if (const auto* map = std::get_if<flutter::EncodableMap>(arguments)) {
        const auto found = map->find(flutter::EncodableValue("capturing"));
        if (found != map->end()) {
          if (const auto* value = std::get_if<bool>(&found->second)) {
            capturing = *value;
          }
        }
      }
    }
    SetWindowTextW(GetHandle(),
                   capturing ? kWindowTitleCapturing : kWindowTitle);
    result->Success();
    return;
  }
  if (call.method_name() == "windowTitle") {
    wchar_t title[256] = {};
    GetWindowTextW(GetHandle(), title, 256);
    result->Success(flutter::EncodableValue(Utf8FromUtf16(title)));
    return;
  }
  if (call.method_name() != "grab") {
    result->NotImplemented();
    return;
  }
  const int scale = IntArgument(call.arguments(), "scalePercent", 100);
  const int quality = IntArgument(call.arguments(), "quality", 70);
  const HWND window = GetHandle();
  // Reading and encoding the screen takes long enough to be felt, so it is
  // done off the thread that draws the app.
  auto* answer = new GrabAnswer{ScreenFrame(), std::move(result)};
  std::thread([window, answer, scale, quality]() {
    answer->frame = GrabPrimaryScreen(scale, quality);
    // If the window is gone the app is closing and no one is left to
    // answer; the small record is left to the ending process.
    PostMessage(window, kGrabDoneMessage, 0,
                reinterpret_cast<LPARAM>(answer));
  }).detach();
}

void FlutterWindow::OnDestroy() {
  capture_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (message == kGrabDoneMessage) {
    std::unique_ptr<GrabAnswer> answer(
        reinterpret_cast<GrabAnswer*>(lparam));
    if (!flutter_controller_) {
      // The engine is gone; its answer object must not be used any more.
      answer->result.release();
      return 0;
    }
    if (answer->frame.error.empty()) {
      answer->result->Success(flutter::EncodableValue(flutter::EncodableMap{
          {flutter::EncodableValue("width"),
           flutter::EncodableValue(answer->frame.width)},
          {flutter::EncodableValue("height"),
           flutter::EncodableValue(answer->frame.height)},
          {flutter::EncodableValue("bytes"),
           flutter::EncodableValue(std::move(answer->frame.jpeg))},
      }));
    } else {
      answer->result->Error("failed", answer->frame.error);
    }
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
