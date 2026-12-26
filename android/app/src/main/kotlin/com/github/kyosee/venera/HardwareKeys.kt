package com.github.kyosee.venera

import android.view.InputDevice
import android.view.KeyEvent
import io.flutter.plugin.common.EventChannel

/**
 * Forwards gamepad, DPAD and media key events to Flutter over `venera/keys`.
 *
 * Events are consumed so Android does not move focus; normal keyboard keys,
 * Back and Menu are left to the regular Flutter key pipeline / system.
 * Payload: `<source>:<androidKeyCode>` with an optional `:repeat` suffix.
 */
class HardwareKeys : EventChannel.StreamHandler {
    private val sinks = mutableListOf<EventChannel.EventSink>()

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        if (!sinks.contains(events)) sinks.add(events)
    }

    override fun onCancel(arguments: Any?) {
        if (sinks.isNotEmpty()) sinks.removeAt(sinks.size - 1)
    }

    fun handleKeyEvent(event: KeyEvent): Boolean {
        val keyCode = event.keyCode
        if (keyCode == KeyEvent.KEYCODE_BACK || keyCode == KeyEvent.KEYCODE_MENU) {
            return false
        }
        val source = classify(event) ?: return false
        when (event.action) {
            KeyEvent.ACTION_DOWN, KeyEvent.ACTION_MULTIPLE -> {
                val repeat =
                    event.action == KeyEvent.ACTION_MULTIPLE || event.repeatCount > 0
                val payload = if (repeat) "$source:$keyCode:repeat" else "$source:$keyCode"
                for (sink in sinks.toList()) {
                    sink.success(payload)
                }
            }
            KeyEvent.ACTION_UP -> Unit
            else -> return false
        }
        return true
    }

    private fun classify(event: KeyEvent): String? {
        val keyCode = event.keyCode
        val isGamepad =
            event.isFromSource(InputDevice.SOURCE_GAMEPAD) ||
                event.isFromSource(InputDevice.SOURCE_JOYSTICK)
        if (isGamepad || keyCode in KeyEvent.KEYCODE_BUTTON_A..KeyEvent.KEYCODE_BUTTON_MODE) {
            return "gamepad"
        }
        if (keyCode in KeyEvent.KEYCODE_DPAD_UP..KeyEvent.KEYCODE_DPAD_CENTER &&
            event.isFromSource(InputDevice.SOURCE_DPAD) &&
            !event.isFromSource(InputDevice.SOURCE_KEYBOARD)
        ) {
            return "dpad"
        }
        if (keyCode in mediaKeys) return "media"
        return null
    }

    companion object {
        private val mediaKeys = setOf(
            KeyEvent.KEYCODE_HEADSETHOOK,
            KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE,
            KeyEvent.KEYCODE_MEDIA_STOP,
            KeyEvent.KEYCODE_MEDIA_NEXT,
            KeyEvent.KEYCODE_MEDIA_PREVIOUS,
            KeyEvent.KEYCODE_MEDIA_REWIND,
            KeyEvent.KEYCODE_MEDIA_FAST_FORWARD,
            KeyEvent.KEYCODE_MEDIA_PLAY,
            KeyEvent.KEYCODE_MEDIA_PAUSE,
            KeyEvent.KEYCODE_MEDIA_CLOSE,
            KeyEvent.KEYCODE_MEDIA_EJECT,
            KeyEvent.KEYCODE_MEDIA_RECORD,
        )
    }
}
