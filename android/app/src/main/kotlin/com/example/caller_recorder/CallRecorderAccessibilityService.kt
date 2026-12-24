package com.example.caller_recorder

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent

/**
 * Minimal AccessibilityService used to improve microphone capture reliability
 * during active calls on Android 10–16 devices that allow it.
 *
 * It does NOT read screen contents or collect any UI data.
 */
class CallRecorderAccessibilityService : AccessibilityService() {
    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // Intentionally no-op: we do not inspect screen content.
    }

    override fun onInterrupt() {
        // Nothing to interrupt.
    }
}
