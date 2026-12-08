#include "screen_grabber.h"

#include <windows.h>

#include <objidl.h>

#include <algorithm>
#include <cmath>
#include <cstring>

// The GDI+ headers use the min and max macros, which this project switches
// off (NOMINMAX). They are given the standard functions instead.
namespace Gdiplus {
using std::max;
using std::min;
}  // namespace Gdiplus
#include <gdiplus.h>

namespace {

// Starts GDI+ once for the life of the process. It is not shut down: the
// process ending releases it, and a capture may be running on another thread
// until then.
bool EnsureGdiplus() {
  static const bool started = []() {
    Gdiplus::GdiplusStartupInput input;
    ULONG_PTR token = 0;
    return Gdiplus::GdiplusStartup(&token, &input, nullptr) == Gdiplus::Ok;
  }();
  return started;
}

bool FindJpegEncoder(CLSID* clsid) {
  UINT count = 0;
  UINT size = 0;
  if (Gdiplus::GetImageEncodersSize(&count, &size) != Gdiplus::Ok ||
      size == 0) {
    return false;
  }
  std::vector<uint8_t> buffer(size);
  auto* encoders = reinterpret_cast<Gdiplus::ImageCodecInfo*>(buffer.data());
  if (Gdiplus::GetImageEncoders(count, size, encoders) != Gdiplus::Ok) {
    return false;
  }
  for (UINT i = 0; i < count; ++i) {
    if (wcscmp(encoders[i].MimeType, L"image/jpeg") == 0) {
      *clsid = encoders[i].Clsid;
      return true;
    }
  }
  return false;
}

int Scaled(int side, int scale_percent) {
  return std::max(1, static_cast<int>(std::lround(side * scale_percent / 100.0)));
}

// Encodes |bitmap| as JPEG into |out|.
bool EncodeJpeg(HBITMAP bitmap, int quality, std::vector<uint8_t>* out) {
  CLSID encoder;
  if (!FindJpegEncoder(&encoder)) {
    return false;
  }
  Gdiplus::Bitmap image(bitmap, nullptr);
  ULONG quality_value = static_cast<ULONG>(quality);
  Gdiplus::EncoderParameters parameters;
  parameters.Count = 1;
  parameters.Parameter[0].Guid = Gdiplus::EncoderQuality;
  parameters.Parameter[0].Type = Gdiplus::EncoderParameterValueTypeLong;
  parameters.Parameter[0].NumberOfValues = 1;
  parameters.Parameter[0].Value = &quality_value;

  IStream* stream = nullptr;
  if (FAILED(CreateStreamOnHGlobal(nullptr, TRUE, &stream)) || !stream) {
    return false;
  }
  bool done = false;
  if (image.Save(stream, &encoder, &parameters) == Gdiplus::Ok) {
    STATSTG stat = {};
    HGLOBAL global = nullptr;
    if (SUCCEEDED(stream->Stat(&stat, STATFLAG_NONAME)) &&
        SUCCEEDED(GetHGlobalFromStream(stream, &global)) && global) {
      const size_t length = static_cast<size_t>(stat.cbSize.QuadPart);
      if (const void* data = GlobalLock(global)) {
        out->resize(length);
        std::memcpy(out->data(), data, length);
        GlobalUnlock(global);
        done = length > 0;
      }
    }
  }
  stream->Release();
  return done;
}

}  // namespace

ScreenFrame GrabPrimaryScreen(int scale_percent, int quality) {
  ScreenFrame frame;
  if (!EnsureGdiplus()) {
    frame.error = "GDI+ did not start";
    return frame;
  }
  scale_percent = std::clamp(scale_percent, 1, 100);
  quality = std::clamp(quality, 1, 100);

  // The process is DPI aware (see runner.exe.manifest), so these are real
  // pixels of the primary screen.
  const int screen_width = GetSystemMetrics(SM_CXSCREEN);
  const int screen_height = GetSystemMetrics(SM_CYSCREEN);
  if (screen_width <= 0 || screen_height <= 0) {
    frame.error = "no screen";
    return frame;
  }
  const int width = Scaled(screen_width, scale_percent);
  const int height = Scaled(screen_height, scale_percent);

  HDC screen = GetDC(nullptr);
  HDC memory = screen ? CreateCompatibleDC(screen) : nullptr;
  HBITMAP bitmap =
      screen ? CreateCompatibleBitmap(screen, width, height) : nullptr;
  bool copied = false;
  if (memory && bitmap) {
    HGDIOBJ previous = SelectObject(memory, bitmap);
    // Averages the pixels when the picture is made smaller.
    SetStretchBltMode(memory, HALFTONE);
    SetBrushOrgEx(memory, 0, 0, nullptr);
    copied = StretchBlt(memory, 0, 0, width, height, screen, 0, 0,
                        screen_width, screen_height,
                        SRCCOPY | CAPTUREBLT) != FALSE;
    SelectObject(memory, previous);
  }
  if (memory) {
    DeleteDC(memory);
  }
  if (screen) {
    ReleaseDC(nullptr, screen);
  }

  if (!copied) {
    frame.error = "the screen could not be read";
  } else if (!EncodeJpeg(bitmap, quality, &frame.jpeg)) {
    frame.error = "the picture could not be encoded";
  } else {
    frame.width = width;
    frame.height = height;
  }
  if (bitmap) {
    DeleteObject(bitmap);
  }
  return frame;
}
