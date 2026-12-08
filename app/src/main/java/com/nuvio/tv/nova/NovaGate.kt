package com.nuvio.tv.nova

import android.app.Activity
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.produceState
import kotlinx.coroutines.delay
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.nuvio.tv.BuildConfig
import com.nuvio.tv.core.qr.QrCodeGenerator

private val NovaRed = Color(0xFFDC2626)
private val NovaGold = Color(0xFFFBBF24)
private val NovaBg = Color(0xFF0B0B0F)
private val NovaText = Color(0xFFF5F5F5)
private val NovaMuted = Color(0xFFA1A1AA)

/**
 * Envuelve toda la app: solo muestra [content] si la tele esta enlazada
 * y el servicio esta activo.
 */
@Composable
fun NovaGate(content: @Composable () -> Unit) {
    val state by NovaGuard.state.collectAsState()
    val active = state as? NovaState.Active
    if (active != null) {
        Box(Modifier.fillMaxSize()) {
            content()
            active.untilMillis?.let { CreditWarning(it) }
        }
        return
    }

    val activity = LocalContext.current as? Activity
    BackHandler { activity?.finish() }

    Box(
        modifier = Modifier.fillMaxSize().background(NovaBg),
        contentAlignment = Alignment.Center
    ) {
        when (val s = state) {
            NovaState.Checking -> NovaLogo(size = 160)
            is NovaState.NeedsPairing -> PairingScreen(s)
            is NovaState.Suspended -> SuspendedScreen()
            is NovaState.Active -> Unit
        }
    }
}

@Composable
private fun PairingScreen(s: NovaState.NeedsPairing) {
    Row(
        modifier = Modifier.padding(64.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(64.dp)
    ) {
        Column(modifier = Modifier.width(520.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                NovaLogo(size = 64)
                Spacer(Modifier.width(16.dp))
                Text("nova tv", color = NovaText, fontSize = 34.sp, fontWeight = FontWeight.Medium)
                Spacer(Modifier.width(12.dp))
                Box(
                    Modifier.clip(RoundedCornerShape(50)).background(NovaGold)
                        .padding(horizontal = 14.dp, vertical = 4.dp)
                ) {
                    Text("premium", color = Color(0xFF7C2D12), fontSize = 16.sp, fontWeight = FontWeight.Medium)
                }
            }
            Spacer(Modifier.height(40.dp))
            Text("Activa esta televisión", color = NovaText, fontSize = 30.sp, fontWeight = FontWeight.Medium)
            Spacer(Modifier.height(12.dp))
            Text(
                "Pide al titular de la cuenta que ingrese este código en el panel de Nova TV Premium.",
                color = NovaMuted, fontSize = 18.sp
            )
            Spacer(Modifier.height(32.dp))
            when {
                s.code != null -> Text(
                    s.code.chunked(3).joinToString("  "),
                    color = NovaText, fontSize = 64.sp, fontWeight = FontWeight.Medium,
                    letterSpacing = 8.sp
                )
                s.offline -> Text(
                    if (NovaGuard.isConfigured) "Sin conexión. Revisa el internet de la televisión."
                    else "Falta configurar el servidor de Nova TV.",
                    color = NovaRed, fontSize = 20.sp
                )
                else -> Text("Generando código…", color = NovaMuted, fontSize = 20.sp)
            }
        }

        val panelUrl = BuildConfig.NOVA_PANEL_URL
        if (s.code != null && panelUrl.isNotBlank()) {
            val sep = if (panelUrl.contains("?")) "&" else "?"
            val qr = remember(s.code) {
                QrCodeGenerator.generate("$panelUrl${sep}code=${s.code}", size = 512).asImageBitmap()
            }
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Image(bitmap = qr, contentDescription = "QR para enlazar", modifier = Modifier.size(260.dp))
                Spacer(Modifier.height(12.dp))
                Text("O escanéalo con el celular", color = NovaMuted, fontSize = 16.sp)
            }
        }
    }
}

@Composable
private fun SuspendedScreen() {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = Modifier.padding(64.dp)
    ) {
        NovaLogo(size = 120, dimmed = true)
        Spacer(Modifier.height(40.dp))
        Text(
            "Servicio suspendido",
            color = NovaText, fontSize = 48.sp, fontWeight = FontWeight.Medium,
            textAlign = TextAlign.Center
        )
        Spacer(Modifier.height(16.dp))
        Text(
            "Contactar a tu proveedor de servicio para reactivar",
            color = NovaMuted, fontSize = 24.sp, textAlign = TextAlign.Center
        )
        Spacer(Modifier.height(48.dp))
        Box(
            Modifier.clip(RoundedCornerShape(50)).background(Color(0x33DC2626))
                .padding(horizontal = 20.dp, vertical = 8.dp)
        ) {
            Text("Plan Premium · inactivo", color = NovaRed, fontSize = 16.sp, fontWeight = FontWeight.Medium)
        }
    }
}

/** Logo: cuadro rojo con N blanca redondeada y estrella dorada. */
@Composable
fun NovaLogo(size: Int, dimmed: Boolean = false) {
    Canvas(modifier = Modifier.size(size.dp)) {
        val w = this.size.width
        val bg = if (dimmed) Color(0xFF3F3F46) else NovaRed
        drawRoundRect(bg, cornerRadius = androidx.compose.ui.geometry.CornerRadius(w * 0.22f))
        val n = Path().apply {
            moveTo(w * 0.33f, w * 0.72f)
            lineTo(w * 0.33f, w * 0.28f)
            lineTo(w * 0.67f, w * 0.72f)
            lineTo(w * 0.67f, w * 0.28f)
        }
        drawPath(n, Color.White, style = Stroke(width = w * 0.11f, cap = StrokeCap.Round, join = StrokeJoin.Round))
        if (!dimmed) drawCircle(NovaGold, radius = w * 0.045f, center = Offset(w * 0.84f, w * 0.17f))
    }
}

/** Aviso en la esquina cuando quedan menos de 2 dias de saldo. */
@Composable
private fun CreditWarning(untilMillis: Long) {
    val now by produceState(System.currentTimeMillis(), untilMillis) {
        while (true) {
            value = System.currentTimeMillis()
            NovaGuard.expireIfNeeded()
            delay(30_000)
        }
    }
    val left = untilMillis - now
    if (left > 48L * 3600_000L || left <= 0) return
    val hours = left / 3600_000L
    val text = when {
        hours >= 24 -> "Tu servicio vence en 1 día"
        hours >= 1 -> "Tu servicio vence en $hours h"
        else -> "Tu servicio vence en ${(left / 60_000L).coerceAtLeast(1)} min"
    }
    Box(Modifier.fillMaxSize().padding(24.dp), contentAlignment = Alignment.TopEnd) {
        Row(
            Modifier.clip(RoundedCornerShape(50)).background(Color(0xE6111114))
                .padding(horizontal = 18.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Box(Modifier.size(10.dp).clip(RoundedCornerShape(50)).background(if (hours < 6) NovaRed else NovaGold))
            Spacer(Modifier.width(10.dp))
            Text(text, color = NovaText, fontSize = 16.sp, fontWeight = FontWeight.Medium)
            Text("  ·  Recarga tus créditos", color = NovaMuted, fontSize = 16.sp)
        }
    }
}
