package com.rond.rond.alarms

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import kotlin.concurrent.thread
import kotlin.math.PI
import kotlin.math.sin

object AlarmTonePlayer {
    @Volatile
    private var playingAlarm = false
    @Volatile
    private var playingPreview = false

    private var alarmThread: Thread? = null
    private var previewThread: Thread? = null
    private var mediaPlayer: MediaPlayer? = null

    fun startAlarm(context: Context, key: String, customUri: String?) {
        stopAlarm()
        stopPreview()
        playingAlarm = true
        if (key == "custom" && !customUri.isNullOrBlank()) {
            if (playUri(context, Uri.parse(customUri), looping = true)) return
        }
        alarmThread = thread(start = true, isDaemon = true, name = "RondAlarmTone") {
            loopSynthesized(key, isActive = { playingAlarm }, looping = true)
        }
    }

    fun stopAlarm() {
        playingAlarm = false
        stopMediaPlayer()
        try {
            alarmThread?.join(250)
        } catch (_: Throwable) {
        }
        alarmThread = null
    }

    fun preview(context: Context, key: String, customUri: String?) {
        stopPreview()
        playingPreview = true
        if (key == "custom" && !customUri.isNullOrBlank()) {
            if (playUri(context, Uri.parse(customUri), looping = false)) return
        }
        previewThread = thread(start = true, isDaemon = true, name = "RondPreviewTone") {
            loopSynthesized(key, isActive = { playingPreview }, looping = false)
            playingPreview = false
        }
    }

    fun stopPreview() {
        playingPreview = false
        if (!playingAlarm) {
            stopMediaPlayer()
        }
        try {
            previewThread?.join(250)
        } catch (_: Throwable) {
        }
        previewThread = null
    }

    private fun playUri(context: Context, uri: Uri, looping: Boolean): Boolean = try {
        stopMediaPlayer()
        mediaPlayer = MediaPlayer().apply {
            setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            setDataSource(context.applicationContext, uri)
            isLooping = looping
            setOnCompletionListener {
                if (!looping) {
                    playingPreview = false
                    stopMediaPlayer()
                }
            }
            prepare()
            start()
        }
        true
    } catch (_: Throwable) {
        stopMediaPlayer()
        false
    }

    private fun stopMediaPlayer() {
        val player = mediaPlayer ?: return
        mediaPlayer = null
        try {
            if (player.isPlaying) player.stop()
        } catch (_: Throwable) {
        }
        try {
            player.release()
        } catch (_: Throwable) {
        }
    }

    private fun loopSynthesized(key: String, isActive: () -> Boolean, looping: Boolean) {
        val sampleRate = 22050
        val pcm = buildPattern(key, sampleRate)
        val minBuf = AudioTrack.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
        )
        val bufSize = maxOf(minBuf, pcm.size * 2)
        val track = try {
            AudioTrack(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(sampleRate)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build(),
                bufSize,
                AudioTrack.MODE_STREAM,
                AudioManager.AUDIO_SESSION_ID_GENERATE,
            )
        } catch (_: Throwable) {
            return
        }

        try {
            track.play()
            do {
                var offset = 0
                while (offset < pcm.size && isActive()) {
                    val chunk = minOf(2048, pcm.size - offset)
                    val written = track.write(pcm, offset, chunk)
                    if (written <= 0) break
                    offset += written
                }
            } while (looping && isActive())
        } catch (_: Throwable) {
        } finally {
            try {
                track.stop()
            } catch (_: Throwable) {
            }
            try {
                track.release()
            } catch (_: Throwable) {
            }
        }
    }

    private fun buildPattern(key: String, sr: Int): ShortArray {
        val totalSamples = sr * 2 // 2-second loop
        val out = ShortArray(totalSamples)
        for (i in 0 until totalSamples) {
            val t = i.toDouble() / sr
            val sample = when (key) {
                "classic_bell" -> {
                    // Rapid dual-bell ring for 0.8s, pause 0.3s, repeat
                    val local = t % 1.1
                    if (local < 0.75) {
                        val mod = if (((local * 18).toInt() % 2) == 0) 1.0 else 0.35
                        0.45 * mod * (sin(2 * PI * 1180 * t) + 0.6 * sin(2 * PI * 1560 * t))
                    } else 0.0
                }
                "siren" -> {
                    val cycle = t % 2.0
                    val freq = if (cycle < 1.0) 620.0 + 460.0 * cycle else 1080.0 - 460.0 * (cycle - 1.0)
                    0.55 * sin(2 * PI * freq * t)
                }
                "gentle_rise" -> {
                    val step = (t / 0.4).toInt() % 5
                    val freqs = doubleArrayOf(523.25, 659.25, 783.99, 1046.50, 0.0)
                    val f = freqs[step]
                    if (f == 0.0) 0.0 else {
                        val local = (t % 0.4) / 0.4
                        val env = sin(PI * local) * (0.35 + 0.15 * step)
                        env * sin(2 * PI * f * t)
                    }
                }
                "loud_horn" -> {
                    val local = t % 1.0
                    if (local < 0.55) {
                        0.55 * (sin(2 * PI * 440 * t) + 0.7 * sin(2 * PI * 554.37 * t) + 0.5 * sin(2 * PI * 659.25 * t)) / 1.8
                    } else 0.0
                }
                else -> {
                    // beacon: clean 2-beep pulse
                    val local = t % 1.4
                    if (local < 0.22 || (local in 0.34..0.56)) {
                        0.55 * sin(2 * PI * 880 * t)
                    } else 0.0
                }
            }
            val clamped = (sample * 24000).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt())
            out[i] = clamped.toShort()
        }
        return out
    }
}
