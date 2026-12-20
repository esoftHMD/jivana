import os
import re
import xml.etree.ElementTree as ET

pkg_dir = "android/app/src/main/kotlin/net/barokaallah/jivana/jivana_noc"
os.makedirs(pkg_dir, exist_ok=True)

# 1. Tulis AppUpdaterHelper.kt (DownloadManager + Auto-Install via FileProvider)
updater_kt = """package net.barokaallah.jivana.jivana_noc

import android.app.DownloadManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import android.widget.Toast
import androidx.core.content.FileProvider
import java.io.File

object AppUpdaterHelper {
    private var downloadIdAktif: Long = -1L
    private var fileApkTarget: File? = null
    private var receiverTerdaftar: BroadcastReceiver? = null

    fun mulaiDownloadDanInstall(context: Context, urlApk: String, namaVersi: String) {
        try {
            val appCtx = context.applicationContext

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                if (!appCtx.packageManager.canRequestPackageInstalls()) {
                    Toast.makeText(appCtx, "Aktifkan izin 'Pasang aplikasi tidak dikenal' untuk JIVANA, lalu coba lagi.", Toast.LENGTH_LONG).show()
                    val intentIzin = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES).apply {
                        data = Uri.parse("package:${appCtx.packageName}")
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    appCtx.startActivity(intentIzin)
                    return
                }
            }

            val versiBersih = namaVersi.replace(Regex("[^0-9A-Za-z._-]"), "").ifEmpty { "update" }
            val namaFile = "JIVANA-v$versiBersih.apk"

            val dirDownload = appCtx.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
            if (dirDownload != null && !dirDownload.exists()) dirDownload.mkdirs()

            fileApkTarget = File(dirDownload, namaFile).apply {
                if (exists()) delete()
            }

            val dm = appCtx.getSystemService(Context.DOWNLOAD_SERVICE) as? DownloadManager ?: return
            val req = DownloadManager.Request(Uri.parse(urlApk)).apply {
                setTitle("Mengunduh Update JIVANA v$versiBersih")
                setDescription("Menunggu unduhan selesai, layar instalasi akan muncul otomatis...")
                setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                setDestinationUri(Uri.fromFile(fileApkTarget))
                setMimeType("application/vnd.android.package-archive")
            }

            if (receiverTerdaftar == null) {
                receiverTerdaftar = object : BroadcastReceiver() {
                    override fun onReceive(ctx: Context, intent: Intent) {
                        val idSelesai = intent.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -1L)
                        val target = fileApkTarget
                        if (idSelesai == downloadIdAktif && target != null && target.exists()) {
                            bukaInstallerApk(ctx, target)
                        }
                    }
                }
                val filter = IntentFilter(DownloadManager.ACTION_DOWNLOAD_COMPLETE)
                if (Build.VERSION.SDK_INT >= 33) {
                    appCtx.registerReceiver(receiverTerdaftar, filter, Context.RECEIVER_EXPORTED)
                } else {
                    appCtx.registerReceiver(receiverTerdaftar, filter)
                }
            }

            downloadIdAktif = dm.enqueue(req)
            Toast.makeText(appCtx, "Mengunduh pembaruan di latar belakang...", Toast.LENGTH_SHORT).show()
        } catch (e: Exception) {
            try {
                val browserIntent = Intent(Intent.ACTION_VIEW, Uri.parse(urlApk)).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.applicationContext.startActivity(browserIntent)
            } catch (_: Exception) {}
        }
    }

    private fun bukaInstallerApk(context: Context, fileApk: File) {
        try {
            val apkUri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", fileApk)
            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(apkUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(installIntent)
        } catch (_: Exception) {}
    }
}
"""

with open(os.path.join(pkg_dir, "AppUpdaterHelper.kt"), "w", encoding="utf-8") as f:
    f.write(updater_kt)

# 2. Tulis MainActivity.kt dengan MethodChannel 'net.barokaallah.jivana/updater'
main_kt = """package net.barokaallah.jivana.jivana_noc

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "net.barokaallah.jivana/updater"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "downloadAndInstall") {
                val url = call.argument<String>("url") ?: ""
                val version = call.argument<String>("version") ?: "update"
                AppUpdaterHelper.mulaiDownloadDanInstall(this, url, version)
                result.success(true)
            } else {
                result.notImplemented()
            }
        }
    }
}
"""

with open(os.path.join(pkg_dir, "MainActivity.kt"), "w", encoding="utf-8") as f:
    f.write(main_kt)

# 3. Buat res/xml/file_paths.xml
xml_dir = "android/app/src/main/res/xml"
os.makedirs(xml_dir, exist_ok=True)
ns_android = "http" + "://schemas.android" + ".com/apk/res/android"
fp_xml = f'''<?xml version="1.0" encoding="utf-8"?>
<paths xmlns:android="{ns_android}">
    <external-files-path name="my_downloads" path="Download/" />
    <external-path name="my_images" path="." />
    <cache-path name="my_cache_images" path="." />
</paths>
'''
with open(os.path.join(xml_dir, "file_paths.xml"), "w", encoding="utf-8") as f:
    f.write(fp_xml)



# 4. Perbarui AndroidManifest.xml (Izin INTERNET, REQUEST_INSTALL_PACKAGES & FileProvider)
m_path = "android/app/src/main/AndroidManifest.xml"
with open(m_path, "r", encoding="utf-8") as f:
    raw_xml = f.read()

ns_match = re.search(r'xmlns:android="([^"]+)"', raw_xml)
ANDROID_NS = ns_match.group(1) if ns_match else ns_android
ET.register_namespace("android", ANDROID_NS)

tree = ET.parse(m_path)
root = tree.getroot()
def a(attr): return f"{{{ANDROID_NS}}}{attr}"

izin_wajib = [
    "android.permission.INTERNET",
    "android.permission.REQUEST_INSTALL_PACKAGES",
]
izin_ada = {el.get(a("name")) for el in root.findall("uses-permission")}
for izin in izin_wajib:
    if izin not in izin_ada:
        root.insert(0, ET.Element("uses-permission", {a("name"): izin}))

app_el = root.find("application")
provider_ada = any(el.get(a("authorities")) == "${applicationId}.fileprovider" for el in app_el.findall("provider"))
if not provider_ada:
    prov = ET.SubElement(app_el, "provider", {
        a("name"): "androidx.core.content.FileProvider",
        a("authorities"): "${applicationId}.fileprovider",
        a("exported"): "false",
        a("grantUriPermissions"): "true",
    })
    ET.SubElement(prov, "meta-data", {
        a("name"): "android.support.FILE_PROVIDER_PATHS",
        a("resource"): "@xml/file_paths",
    })

ET.indent(tree, space="    ")
tree.write(m_path, encoding="utf-8", xml_declaration=True)
print("Konfigurasi Auto-Updater Android JIVANA berhasil diterapkan!")
