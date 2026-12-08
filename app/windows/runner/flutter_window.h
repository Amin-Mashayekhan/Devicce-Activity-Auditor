#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>

#include <memory>

#include "win32_window.h"

// The window's title, and its title while capture is on: a dot in front,
// which also shows in the taskbar when the window is minimised.
inline constexpr wchar_t kWindowTitle[] = L"Ayna";
inline constexpr wchar_t kWindowTitleCapturing[] = L"\u25CF Ayna";

// The window that hosts the Flutter view. It also answers the app's requests
// for a picture of the screen (see screen_grabber.h) and marks its title
// while capture is on.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // The channel the Dart side asks for pictures of the screen on.
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      capture_channel_;

  void HandleCaptureCall(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
