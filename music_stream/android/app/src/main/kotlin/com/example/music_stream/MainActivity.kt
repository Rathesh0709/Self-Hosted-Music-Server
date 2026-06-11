package com.example.music_stream

import com.ryanheise.audioservice.AudioServiceActivity

// Extends AudioServiceActivity so audio_service can attach the background
// playback service to this single FlutterEngine.
class MainActivity : AudioServiceActivity()
