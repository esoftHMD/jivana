import os
import re
import glob
import subprocess
import xml.etree.ElementTree as ET

pkg_dir = "android/app/src/main/kotlin/net/barokaallah/jivana/jivana_noc"
os.makedirs(pkg_dir, exist_ok=True)

# 1. AppUpdaterHelper.kt (DownloadManager + Auto-Install via FileProvider)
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
            Toast.makeText(appCtx, "Mengunduh update di latar belakang...", Toast.LENGTH_SHORT).show()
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

# 2. MainActivity.kt (MethodChannel dengan ambilJsonGithub, downloadAndInstall & bukaUrlEksternal)
main_kt = """package net.barokaallah.jivana.jivana_noc

import android.net.Uri
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.HttpURLConnection
import java.net.URL

class MainActivity : FlutterActivity() {
    private val CHANNEL = "net.barokaallah.jivana/updater"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            window.statusBarColor = android.graphics.Color.parseColor("#6EA7D4")
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "ambilJsonGithub" -> {
                    val urlStr = call.argument<String>("url") ?: ""
                    Thread {
                        var jsonResult = ""
                        try {
                            val url = URL(urlStr)
                            val conn = url.openConnection() as HttpURLConnection
                            conn.requestMethod = "GET"
                            conn.setRequestProperty("User-Agent", "JIVANA-Android-App")
                            conn.setRequestProperty("Accept", "application/vnd.github+json, application/json")
                            conn.instanceFollowRedirects = true
                            conn.connectTimeout = 10000
                            conn.readTimeout = 10000
                            conn.useCaches = false
                            if (conn.responseCode == 200) {
                                val br = BufferedReader(InputStreamReader(conn.inputStream, "UTF-8"))
                                val sb = StringBuilder()
                                var line: String?
                                while (br.readLine().also { line = it } != null) {
                                    sb.append(line)
                                }
                                br.close()
                                jsonResult = sb.toString()
                            }
                        } catch (_: Exception) {}
                        runOnUiThread { result.success(jsonResult) }
                    }.start()
                }
                "downloadAndInstall" -> {
                    val url = call.argument<String>("url") ?: ""
                    val version = call.argument<String>("version") ?: "update"
                    AppUpdaterHelper.mulaiDownloadDanInstall(this, url, version)
                    result.success(true)
                }
                "bukaUrlEksternal" -> {
                    val urlStr = call.argument<String>("url") ?: ""
                    try {
                        val intent = android.content.Intent(android.content.Intent.ACTION_VIEW, Uri.parse(urlStr)).apply {
                            addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
"""

with open(os.path.join(pkg_dir, "MainActivity.kt"), "w", encoding="utf-8") as f:
    f.write(main_kt)

# 3. Buat res/xml/file_paths.xml (Namespace aman tanpa terpotong)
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

# 4. Perbarui AndroidManifest.xml (Nama Aplikasi + Izin + FileProvider)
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
app_el.set(a("label"), "JIVANA NARA SANTA")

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

# 5. Hapus Ikon Bawaan Flutter & Pasang Ikon Logo JIVANA NARA SANTA
for old_icon in glob.glob("android/app/src/main/res/mipmap-*/ic_launcher*"):
    os.remove(old_icon)

anydpi_dir = "android/app/src/main/res/mipmap-anydpi-v26"
drawable_dir = "android/app/src/main/res/drawable"
os.makedirs(anydpi_dir, exist_ok=True)
os.makedirs(drawable_dir, exist_ok=True)

bg_xml = f'''<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="{ns_android}" android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#6EA7D4" android:pathData="M0,0h108v108h-108z"/>
</vector>
'''
fg_xml = f'''<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="{ns_android}" android:width="108dp" android:height="108dp" android:viewportWidth="100" android:viewportHeight="100">
    <group android:translateX="18" android:translateY="18" android:scaleX="0.64" android:scaleY="0.64">
        <path android:fillColor="#FFFFFF" android:pathData="M67,24.5 A9.5,9.5 0 1,0 67,43.5 A9.5,9.5 0 1,0 67,24.5 Z"/>
        <path android:strokeColor="#FFFFFF" android:strokeWidth="13" android:strokeLineCap="round" android:fillColor="#00000000" android:pathData="M31,61 C44,68 62,63 67,48"/>
    </group>
</vector>
'''
adaptive_xml = f'''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="{ns_android}">
    <background android:drawable="@drawable/ic_launcher_background"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
</adaptive-icon>
'''

with open(os.path.join(drawable_dir, "ic_launcher_background.xml"), "w", encoding="utf-8") as f:
    f.write(bg_xml)
with open(os.path.join(drawable_dir, "ic_launcher_foreground.xml"), "w", encoding="utf-8") as f:
    f.write(fg_xml)
with open(os.path.join(anydpi_dir, "ic_launcher.xml"), "w", encoding="utf-8") as f:
    f.write(adaptive_xml)
with open(os.path.join(anydpi_dir, "ic_launcher_round.xml"), "w", encoding="utf-8") as f:
    f.write(adaptive_xml)

subprocess.run(["pip", "install", "-q", "Pillow"], check=False)
try:
    from PIL import Image, ImageDraw
    sizes = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, px in sizes.items():
        target_dir = f"android/app/src/main/res/{folder}"
        os.makedirs(target_dir, exist_ok=True)
        scale = 4
        s = px * scale
        img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        draw = ImageDraw.Draw(img)
        draw.rounded_rectangle([0, 0, s - 1, s - 1], radius=int(s * 0.24), fill="#6EA7D4")
        cx, cy, r = int(s * 0.67), int(s * 0.34), int(s * 0.095)
        draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill="#FFFFFF")
        pts = list()
        for i in range(61):
            t = i / 60.0
            mt = 1.0 - t
            bx = (mt**3)*0.31 + 3*(mt**2)*t*0.44 + 3*mt*(t**2)*0.62 + (t**3)*0.67
            by = (mt**3)*0.61 + 3*(mt**2)*t*0.68 + 3*mt*(t**2)*0.63 + (t**3)*0.48
            pts.append((bx * s, by * s))
        sw = max(2, int(s * 0.13))
        draw.line(pts, fill="#FFFFFF", width=sw, joint="curve")
        for end_pt in (pts[0], pts[-1]):
            er = sw / 2.0
            draw.ellipse([end_pt[0] - er, end_pt[1] - er, end_pt[0] + er, end_pt[1] + er], fill="#FFFFFF")

        final_img = img.resize((px, px), Image.Resampling.LANCZOS)
        final_img.save(os.path.join(target_dir, "ic_launcher.png"), "PNG")
        final_img.save(os.path.join(target_dir, "ic_launcher_round.png"), "PNG")
except Exception as e:
    print("Peringatan PNG mipmap:", e)

print("Konfigurasi Auto-Updater, Label & Ikon JIVANA berhasil diterapkan!")
