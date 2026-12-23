package com.formacoach.app

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.formacoach.model.*

internal fun discomfortRegionLabel(region: ExerciseDiscomfortRegion): Int = when (region) {
    ExerciseDiscomfortRegion.NECK -> R.string.discomfort_region_neck
    ExerciseDiscomfortRegion.UPPER_BACK -> R.string.discomfort_region_upper_back
    ExerciseDiscomfortRegion.SHOULDERS -> R.string.discomfort_region_shoulders
    ExerciseDiscomfortRegion.LOWER_BACK -> R.string.discomfort_region_lower_back
}

/**
 * Personal library preferences: areas to go easy on (marked or hidden) and muscles the person wants to train more
 * (listed first). Forma never links an area to suggested muscles; both choices are the person's own.
 * Changes apply at once; [resultCount] shows how many exercises the list holds with them.
 */
@Composable
@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
internal fun DiscomfortFocusSheet(
    regions: Set<ExerciseDiscomfortRegion>,
    mode: DiscomfortMode,
    focus: Set<Muscle>,
    resultCount: Int,
    onRegions: (Set<ExerciseDiscomfortRegion>) -> Unit,
    onMode: (DiscomfortMode) -> Unit,
    onFocus: (Set<Muscle>) -> Unit,
    onDismiss: () -> Unit,
) {
    ModalBottomSheet(onDismissRequest = onDismiss, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)) {
        Column(Modifier.fillMaxWidth().padding(horizontal = 20.dp).padding(bottom = 16.dp)) {
            Row(Modifier.fillMaxWidth().heightIn(min = 48.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(
                    stringResource(R.string.discomfort_focus_title),
                    Modifier.weight(1f).semantics { heading() },
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.Bold,
                )
                if (regions.isNotEmpty() || focus.isNotEmpty()) {
                    TextButton(
                        onClick = { onRegions(emptySet()); onFocus(emptySet()) },
                        modifier = Modifier.heightIn(min = 48.dp).testTag("clear_discomfort_filters"),
                    ) { Text(stringResource(R.string.clear_discomfort_filters)) }
                }
            }
            Column(
                Modifier.weight(1f, fill = false).verticalScroll(rememberScrollState()).padding(vertical = 12.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                SheetSectionTitle(R.string.discomfort_areas_title, R.string.discomfort_filter_explainer)
                val columns = if (LocalDensity.current.fontScale > 1.3f) 1 else 2
                ExerciseDiscomfortRegion.entries.chunked(columns).forEach { row ->
                    Row(Modifier.fillMaxWidth().height(IntrinsicSize.Min), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                        row.forEach { region ->
                            AreaTile(region, region in regions, Modifier.weight(1f).fillMaxHeight()) { on ->
                                onRegions(if (on) regions + region else regions - region)
                            }
                        }
                    }
                }
                if (regions.isNotEmpty()) {
                    SingleChoiceSegmentedButtonRow(Modifier.fillMaxWidth()) {
                        DiscomfortMode.entries.forEachIndexed { index, option ->
                            SegmentedButton(
                                selected = mode == option,
                                onClick = { onMode(option) },
                                shape = SegmentedButtonDefaults.itemShape(index, DiscomfortMode.entries.size),
                                modifier = Modifier.testTag("discomfort_mode_${option.name.lowercase()}"),
                            ) { Text(stringResource(if (option == DiscomfortMode.MARK) R.string.discomfort_mode_mark else R.string.discomfort_mode_hide)) }
                        }
                    }
                    Text(
                        stringResource(if (mode == DiscomfortMode.MARK) R.string.discomfort_mode_mark_note else R.string.discomfort_mode_hide_note),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }

                Spacer(Modifier.height(4.dp))
                SheetSectionTitle(R.string.focus_title, R.string.focus_note)
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Muscle.entries.forEach { muscle ->
                        FilterChip(
                            selected = muscle in focus,
                            onClick = { onFocus(if (muscle in focus) focus - muscle else focus + muscle) },
                            label = { Text(stringResource(muscleLabel(muscle))) },
                            modifier = Modifier.testTag("focus_muscle_${muscle.name}"),
                        )
                    }
                }
                Text(
                    stringResource(R.string.discomfort_filter_limits),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
            Button(
                onClick = onDismiss,
                modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp).testTag("discomfort_done"),
            ) { Text(stringResource(R.string.discomfort_show_results, number(resultCount.toDouble(), 0))) }
        }
    }
}

@Composable
private fun SheetSectionTitle(title: Int, note: Int) {
    Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
        Text(stringResource(title), Modifier.semantics { heading() }, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
        Text(stringResource(note), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

/** One area: its name, how many exercises use it, and a tick when chosen, so the state never depends on colour alone. */
@Composable
private fun AreaTile(region: ExerciseDiscomfortRegion, checked: Boolean, modifier: Modifier, onChange: (Boolean) -> Unit) {
    val count = remember(region) { Exercise.entries.count { region.loads(it) } }
    val shape = RoundedCornerShape(16.dp)
    val content = if (checked) MaterialTheme.colorScheme.onPrimaryContainer else MaterialTheme.colorScheme.onSurface
    Surface(
        shape = shape,
        color = if (checked) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceContainerHigh,
        contentColor = content,
        border = if (checked) BorderStroke(1.5.dp, MaterialTheme.colorScheme.primary) else null,
        modifier = modifier
            .clip(shape)
            .toggleable(value = checked, role = Role.Checkbox, onValueChange = onChange)
            .testTag("discomfort_region_${region.name.lowercase()}"),
    ) {
        Row(Modifier.heightIn(min = 64.dp).padding(horizontal = 14.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(stringResource(discomfortRegionLabel(region)), style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.Bold)
                Text(
                    stringResource(R.string.discomfort_region_count, number(count.toDouble(), 0)),
                    style = MaterialTheme.typography.bodySmall,
                    color = if (checked) content else MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
            if (checked) Icon(Icons.Default.CheckCircle, contentDescription = null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(20.dp))
        }
    }
}
