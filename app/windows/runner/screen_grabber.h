#ifndef RUNNER_SCREEN_GRABBER_H_
#define RUNNER_SCREEN_GRABBER_H_

#include <cstdint>
#include <string>
#include <vector>

// One picture of the screen, ready for storing.
struct ScreenFrame {
  std::vector<uint8_t> jpeg;
  int width = 0;
  int height = 0;
  // Empty when the picture was taken.
  std::string error;
};

// Takes a picture of the primary screen, made smaller to |scale_percent|
// (1..100) and encoded as JPEG with |quality| (1..100).
//
// The picture exists in memory only; nothing is written to disk here. Safe to
// call from any thread. The app calls it only while a capture session the
// user started is running.
ScreenFrame GrabPrimaryScreen(int scale_percent, int quality);

#endif  // RUNNER_SCREEN_GRABBER_H_
