package com.tunegocio.vidrio_presupuestos

import android.Manifest
import android.content.pm.PackageManager
import android.media.MediaRecorder
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Grabadora para "Cotiza con tu voz". Usa MediaRecorder del sistema (sin
 * paquetes extra, funciona también en teléfonos sin servicios de Google).
 * Graba AAC mono en la caché de la app; Dart lee el archivo y lo manda a
 * Gemini. Canal: "vidrio/grabadora".
 */
class MainActivity : FlutterActivity() {
    private var grabadora: MediaRecorder? = null
    private var archivo: File? = null
    private var permisoPendiente: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vidrio/grabadora")
            .setMethodCallHandler { llamada, resultado ->
                when (llamada.method) {
                    "permiso" -> pedirPermiso(resultado)
                    "iniciar" -> iniciar(resultado)
                    "nivel" -> resultado.success(nivel())
                    "detener" -> resultado.success(detener())
                    "cancelar" -> {
                        detener()
                        archivo?.delete()
                        resultado.success(null)
                    }
                    else -> resultado.notImplemented()
                }
            }
    }

    private fun tienePermiso() =
        checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

    private fun pedirPermiso(resultado: MethodChannel.Result) {
        if (tienePermiso()) {
            resultado.success(true)
            return
        }
        permisoPendiente?.success(false)
        permisoPendiente = resultado
        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), CODIGO_MICROFONO)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == CODIGO_MICROFONO) {
            val concedido = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            permisoPendiente?.success(concedido)
            permisoPendiente = null
        }
    }

    private fun iniciar(resultado: MethodChannel.Result) {
        if (!tienePermiso()) {
            resultado.error("sin_permiso", "Falta el permiso del micrófono", null)
            return
        }
        detener()
        try {
            val destino = File(cacheDir, "voz_cotizacion.aac")
            destino.delete()
            val r = nuevaGrabadora()
            r.setAudioSource(MediaRecorder.AudioSource.MIC)
            r.setOutputFormat(MediaRecorder.OutputFormat.AAC_ADTS)
            r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            r.setAudioChannels(1)
            r.setAudioSamplingRate(16000)
            r.setAudioEncodingBitRate(32000)
            r.setOutputFile(destino.absolutePath)
            r.prepare()
            r.start()
            grabadora = r
            archivo = destino
            resultado.success(destino.absolutePath)
        } catch (e: Exception) {
            grabadora?.release()
            grabadora = null
            resultado.error("grabadora", e.message, null)
        }
    }

    @Suppress("DEPRECATION")
    private fun nuevaGrabadora(): MediaRecorder =
        if (Build.VERSION.SDK_INT >= 31) MediaRecorder(this) else MediaRecorder()

    /** 0.0 a 1.0: qué tan fuerte se habla (para las barritas). */
    private fun nivel(): Double {
        val r = grabadora ?: return 0.0
        return try {
            (r.maxAmplitude / 32767.0).coerceIn(0.0, 1.0)
        } catch (e: Exception) {
            0.0
        }
    }

    /** Detiene y devuelve la ruta del audio (o null si no había grabación). */
    private fun detener(): String? {
        val r = grabadora ?: return null
        grabadora = null
        return try {
            r.stop()
            archivo?.absolutePath
        } catch (e: Exception) {
            // stop() falla si se grabó menos de un instante: no hay audio útil.
            null
        } finally {
            r.release()
        }
    }

    override fun onDestroy() {
        detener()
        super.onDestroy()
    }

    companion object {
        private const val CODIGO_MICROFONO = 4107
    }
}
