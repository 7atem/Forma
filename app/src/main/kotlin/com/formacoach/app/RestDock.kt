package com.formacoach.app

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.NotificationsNone
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp

/** Rest countdown published by the open workout and drawn in the fixed bar above the navigation. */
@Stable
internal class RestDock {
    var active by mutableStateOf(false)
    var remaining by mutableLongStateOf(0L)
    var total by mutableIntStateOf(0)
    var canEnableNotification by mutableStateOf(false)
    var onAdjust: (Int) -> Unit = {}
    var onStop: () -> Unit = {}
    var onEnableNotification: () -> Unit = {}
}

internal val LocalRestDock = staticCompositionLocalOf { RestDock() }

@Composable
internal fun RestDockBar(dock: RestDock) {
    if (!dock.active) return
    val over = dock.remaining <= 0L
    Surface(
        color = MaterialTheme.colorScheme.primaryContainer,
        contentColor = MaterialTheme.colorScheme.onPrimaryContainer,
        modifier = Modifier.fillMaxWidth().testTag("active_rest_timer"),
    ) {
        Column {
            LinearProgressIndicator(
                progress = { (dock.remaining.toFloat() / dock.total.coerceAtLeast(1)).coerceIn(0f, 1f) },
                color = MaterialTheme.colorScheme.primary,
                trackColor = MaterialTheme.colorScheme.onPrimaryContainer.copy(alpha = 0.16f),
                drawStopIndicator = {},
                // The time beside it says the same thing.
                modifier = Modifier.fillMaxWidth().height(4.dp).clearAndSetSemantics {},
            )
            Row(
                Modifier.fillMaxWidth().padding(start = 16.dp, end = 4.dp, top = 6.dp, bottom = 6.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                Column(Modifier.weight(1f)) {
                    if (over) {
                        Text(
                            stringResource(R.string.rest_over),
                            style = MaterialTheme.typography.titleMedium,
                            modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
                        )
                    } else {
                        Text(stringResource(R.string.rest_label), style = MaterialTheme.typography.labelMedium)
                        Text(
                            // Isolated so minutes stay before seconds in Arabic.
                            "\u2066%d:%02d\u2069".format(java.util.Locale.ROOT, dock.remaining / 60, dock.remaining % 60),
                            style = MaterialTheme.typography.headlineSmall,
                        )
                    }
                }
                if (dock.canEnableNotification && !over) {
                    IconButton(onClick = { dock.onEnableNotification() }, modifier = Modifier.size(48.dp).testTag("rest_enable_notification")) {
                        Icon(Icons.Default.NotificationsNone, contentDescription = stringResource(R.string.enable_timer_notification))
                    }
                }
                if (!over) RestStep(R.string.rest_minus_15) { dock.onAdjust(-15) }
                RestStep(R.string.rest_plus_15) { dock.onAdjust(15) }
                IconButton(onClick = { dock.onStop() }, modifier = Modifier.size(48.dp).testTag("rest_stop")) {
                    Icon(Icons.Default.Close, contentDescription = stringResource(R.string.stop_timer))
                }
            }
        }
    }
}

@Composable
private fun RestStep(label: Int, onClick: () -> Unit) {
    FilledTonalButton(
        onClick = onClick,
        shape = RoundedCornerShape(12.dp),
        contentPadding = PaddingValues(horizontal = 12.dp),
        colors = ButtonDefaults.filledTonalButtonColors(containerColor = MaterialTheme.colorScheme.surface, contentColor = MaterialTheme.colorScheme.onSurface),
        modifier = Modifier.heightIn(min = 48.dp),
    ) { Text(stringResource(label), maxLines = 1) }
}
