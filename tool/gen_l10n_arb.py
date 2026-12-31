"""Source of truth for UI strings: key | Bahasa Indonesia | English. Writes the two ARB files."""
import json,re
T="""
home|Beranda|Home
quran|Al-Qur'an|Quran
journey|Target|Goal
amal|Amal|Amal
profile|Lainnya|More
greeting|Assalamu'alaikum|Assalamu'alaikum
nextPrayer|Shalat berikutnya|Next prayer
inTime|dalam {time}|in {time}
todaySchedule|Jadwal hari ini|Today's schedule
todayTarget|Target hari ini|Today's reading
continueReading|Lanjutkan membaca|Continue reading
startReading|Mulai membaca|Start reading
currentJuz|Juz {n}|Juz {n}
dailyChecklist|Ibadah harian|Daily worship
murottal|Murottal|Recitation
adhanSettings|Pengaturan azan|Adhan settings
prayerTimes|Waktu shalat|Prayer times
setLocation|Atur lokasi|Set location
noLocation|Atur lokasi untuk melihat waktu shalat.|Set a location to see prayer times.
fajr|Subuh|Fajr
sunrise|Terbit|Sunrise
dhuhr|Zuhur|Dhuhr
asr|Asar|Asr
maghrib|Magrib|Maghrib
isha|Isya|Isha
imsak|Imsak|Imsak
tarawih|Tarawih|Tarawih
daysToRamadan|{n} hari menuju Ramadan|{n} days until Ramadan
ramadanEstimate|Perkiraan. Menunggu sidang isbat.|Estimate, pending the official announcement.
continueTarget|Lanjutkan target|Continue today's reading
lastRead|Terakhir dibaca: {v}|Last read: {v}
endOfSession|Akhir sesi setelah {prayer}|End of the after-{prayer} session
endOfToday|Akhir target hari ini|End of today's reading
doneHere|Selesai, tandai sudah dibaca|Done, mark as read
adhanOffTitle|Azan belum aktif|Adhan is off
enable|Aktifkan|Turn on
qibla|Kiblat|Qibla
qiblaBearing|Arah kiblat {n}° dari utara|Qibla is {n}° from north
qiblaAligned|Sudah menghadap kiblat|You are facing the qibla
turnRight|Putar ke kanan {n}°|Turn right {n}°
turnLeft|Putar ke kiri {n}°|Turn left {n}°
north|U|N
qiblaHint|Letakkan ponsel mendatar, jauh dari logam dan magnet.|Hold the phone flat, away from metal and magnets.
qiblaCalibrate|Kompas kurang akurat. Gerakkan ponsel membentuk angka 8 beberapa kali.|Compass accuracy is low. Move the phone in a figure 8 a few times.
qiblaNoSensor|Ponsel ini tidak punya sensor kompas. Gunakan sudut di bawah dengan kompas lain.|This phone has no compass sensor. Use the angle below with another compass.
juzMarkConfirm|Tandai Juz {n} sudah selesai dibaca?|Mark Juz {n} as read?
juzUnmarkConfirm|Hapus tanda selesai pada Juz {n}?|Remove the read mark from Juz {n}?
yes|Ya|Yes
surah|Surah|Surah
juz|Juz|Juz
page|Halaman|Page
ayah|Ayat|Verse
bookmarks|Penanda|Bookmarks
search|Cari|Search
searchHint|Cari surah, ayat, atau kata|Search surah, verse, or word
noResults|Tidak ditemukan. Coba kata lain.|Nothing found. Try another word.
noBookmarks|Belum ada penanda. Ketuk ayat lalu pilih Tandai.|No bookmarks yet. Tap a verse and choose Bookmark.
verses|{n} ayat|{n} verses
meccan|Makkiyah|Meccan
medinan|Madaniyah|Medinan
mushafMode|Mode mushaf|Mushaf mode
ayahMode|Mode ayat|Verse mode
translation|Terjemahan|Translation
transliteration|Transliterasi|Transliteration
arabicSize|Ukuran huruf Arab|Arabic font size
translationSize|Ukuran terjemahan|Translation font size
lineSpacing|Jarak baris|Line spacing
readerSettings|Tampilan bacaan|Reading display
fullScreen|Layar penuh|Full screen
goTo|Buka ayat|Go to verse
markReadHere|Sudah dibaca sampai sini|Mark read up to here
markPage|Tandai halaman ini selesai|Mark this page as read
markedRead|Bacaan dicatat|Reading recorded
bookmark|Tandai|Bookmark
removeBookmark|Hapus penanda|Remove bookmark
copy|Salin|Copy
copied|Disalin|Copied
share|Bagikan|Share
play|Putar|Play
pause|Jeda|Pause
stop|Berhenti|Stop
previous|Sebelumnya|Previous
next|Berikutnya|Next
day|Hari {n}|Day {n}
ofDays|dari {n} hari|of {n} days
completed|Selesai|Completed
remaining|Tersisa|Remaining
juzDone|{n} juz selesai|{n} juz completed
juzLeft|{n} juz tersisa|{n} juz left
khatamPercent|{n}% khatam|{n}% complete
estimated|Perkiraan khatam: {date}|Estimated completion: {date}
streak|{n} hari beruntun|{n}-day streak
catchUp|Perjalanan Qur'an Anda terus berjalan. Mari sesuaikan target hari ini dan lanjutkan.|Your Quran journey is still progressing. Let's adjust today's target and continue.
redistributed|Sisa bacaan dibagi rata ke {n} hari.|Remaining reading is spread over {n} days.
allDone|Alhamdulillah, target khatam selesai.|Alhamdulillah, your completion goal is done.
session|Setelah {prayer}|After {prayer}
range|{from} sampai {to}|{from} to {to}
markSession|Tandai selesai|Mark done
undoSession|Batalkan|Undo
startDate|Tanggal mulai|Start date
duration|Durasi (hari)|Duration (days)
goal|Target khatam|Completion goal
times|{n} kali khatam|{n} completions
custom|Kustom|Custom
sessions|Jadwal sesi|Session schedule
correction|Koreksi progres|Correct progress
correctionHelp|Ketuk juz untuk menandai selesai atau belum.|Tap a juz to mark it done or not done.
calendar|Kalender membaca|Reading calendar
newCycle|Mulai tantangan baru|Start a new challenge
newCycleConfirm|Progres tantangan saat ini akan dikosongkan. Riwayat membaca tetap ada di cadangan yang Anda ekspor.|Progress for the current challenge will be cleared. Export a backup first if you want to keep it.
statistics|Statistik|Statistics
totalJuz|Juz selesai|Juz completed
totalPages|Halaman selesai|Pages completed
totalVerses|Ayat dibaca|Verses read
totalSessions|Sesi membaca|Reading sessions
currentStreak|Beruntun saat ini|Current streak
longestStreak|Beruntun terpanjang|Longest streak
daily|Harian (14 hari)|Daily (14 days)
weekly|Mingguan (8 minggu)|Weekly (8 weeks)
monthly|Bulanan (6 bulan)|Monthly (6 months)
versesUnit|ayat|verses
prayerTracker|Shalat harian|Daily prayers
dhikr|Zikir|Dhikr
morningDhikr|Zikir pagi|Morning dhikr
eveningDhikr|Zikir petang|Evening dhikr
dzikirDone|{done} dari {total} bacaan selesai|{done} of {total} readings done
virtueAndSource|Keutamaan dan rujukan|Virtue and source
dzikirFinished|Selesai|Done
dzikirSource|Teks dan rujukan: fitrahive/dua-dhikr (MIT). Bila ragu, tanyakan kepada ustadz yang Anda percaya.|Text and references: fitrahive/dua-dhikr (MIT). If in doubt, ask a scholar you trust.
tasbih|Tasbih digital|Digital tasbih
reset|Ulang|Reset
tapToCount|Ketuk untuk menghitung|Tap to count
duas|Doa|Duas
duasNote|Doa-doa dari Al-Qur'an|Supplications from the Quran
charity|Sedekah|Charity
amount|Jumlah (Rp)|Amount (IDR)
note|Catatan|Note
save|Simpan|Save
cancel|Batal|Cancel
delete|Hapus|Delete
add|Tambah|Add
monthTotal|Total bulan ini|This month
journal|Jurnal|Journal
reflection|Catatan harian|Daily note
gratitude|Syukur|Gratitude
ramadanReflection|Refleksi Ramadan|Ramadan reflection
privateNote|Tersimpan hanya di perangkat ini.|Stored only on this device.
emptyList|Belum ada catatan.|No entries yet.
ramadan|Ramadan|Ramadan
iftarIn|Berbuka dalam {time}|Iftar in {time}
imsakIn|Imsak dalam {time}|Imsak in {time}
ramadanCalendar|Kalender Ramadan|Ramadan calendar
ramadanChecklist|Ceklis Ramadan|Ramadan checklist
fasting|Puasa|Fasting
charityItem|Sedekah|Charity
quranItem|Tilawah|Quran reading
khatamIn|{n} hari menuju target khatam|{n} days to your completion target
notRamadan|Saat ini bukan bulan Ramadan. Fitur tetap bisa digunakan.|It is not Ramadan now. These tools still work.
location|Lokasi|Location
useGps|Gunakan GPS|Use GPS
chooseCity|Pilih kota|Choose a city
manualCoords|Koordinat manual|Manual coordinates
latitude|Lintang|Latitude
longitude|Bujur|Longitude
gpsWhy|Waktu shalat dihitung di perangkat ini. Untuk nama kota dan foto, koordinat dikirim ke layanan peta Android (Google) dan Wikimedia.|Prayer times are calculated on this device. For the town name and photo, coordinates are sent to Android's map service (Google) and Wikimedia.
gpsFail|Lokasi tidak didapat. Nyalakan GPS dan izinkan akses, atau pilih kota.|Could not get location. Turn on GPS and allow access, or choose a city.
method|Metode perhitungan|Calculation method
asrMethod|Metode Asar|Asr method
asrShafi|Syafi'i, Maliki, Hanbali|Shafi'i, Maliki, Hanbali
asrHanafi|Hanafi|Hanafi
adjustments|Koreksi menit|Minute adjustments
searchCity|Cari kabupaten, kota, atau provinsi|Search regency, city or province
hijriAdjust|Koreksi tanggal Hijriah|Hijri date adjustment
adhan|Azan|Adhan
adhanGlobal|Azan otomatis|Automatic adhan
soundFor|Suara untuk {prayer}|Sound for {prayer}
soundFull|Azan Masjidil Haram|Masjid al-Haram adhan
soundShort|Takbir singkat|Short takbir
soundNotify|Notifikasi biasa|Notification sound
soundSilent|Notifikasi senyap|Silent notification
soundCustom|Suara pilihan sendiri|My own sound
pickSound|Pilih file suara|Choose a sound file
testAdhan|Tes azan|Test adhan
testAlarm|Tes alarm 1 menit (kunci layar)|1-minute alarm test (lock the screen)
testScheduled|Alarm tes dijadwalkan 1 menit lagi.|Test alarm set for 1 minute from now.
volume|Volume azan|Adhan volume
preReminder|Pengingat sebelum shalat|Reminder before prayer
minutes|{n} menit|{n} minutes
off|Mati|Off
fajrNote|Waktu Subuh otomatis memakai rekaman azan Subuh.|Fajr automatically uses the Fajr adhan recording.
permNotif|Izinkan notifikasi|Allow notifications
permExact|Izinkan alarm tepat waktu|Allow exact alarms
permBattery|Kecualikan dari penghemat baterai|Exempt from battery optimisation
permVolume|Volume alarm masih nol, ketuk untuk menaikkan|Alarm volume is zero, tap to raise it
permWhy|Azan memerlukan izin notifikasi dan alarm tepat waktu. Sebagian ponsel juga membatasi aplikasi di latar belakang.|Adhan needs notification and exact-alarm permission. Some phones also restrict background apps.
granted|Sudah diizinkan|Allowed
scheduledCount|{n} alarm terjadwal|{n} alarms scheduled
forceStopNote|Azan memakai volume alarm. Alarm tidak berbunyi bila aplikasi di-Force Stop atau ponsel mati. Di Xiaomi, Oppo, Vivo, dan Realme, aktifkan juga Mulai otomatis untuk Quranly.|The adhan uses the alarm volume. Alarms do not ring if the app is force-stopped or the phone is off. On Xiaomi, Oppo, Vivo and Realme, also turn on Autostart for Quranly.
appearance|Tampilan|Appearance
themeLight|Terang|Light
themeDark|Gelap|Dark
themeSystem|Ikuti sistem|Follow system
language|Bahasa|Language
audio|Audio|Audio
qari|Qari|Reciter
speed|Kecepatan putar|Playback speed
quality|Kualitas audio|Audio quality
high|Tinggi|High
low|Hemat data|Data saver
downloads|Unduhan audio|Audio downloads
downloadSurah|Unduh surah|Download surah
downloading|Mengunduh {n}%|Downloading {n}%
downloaded|Tersedia offline|Available offline
audioError|Audio tidak bisa diputar. Periksa internet atau unduh surah ini.|Audio could not play. Check your connection or download this surah.
repeatOff|Tanpa pengulangan|No repeat
repeatAyah|Ulangi ayat|Repeat verse
repeatSurah|Ulangi surah|Repeat surah
notifications|Notifikasi|Notifications
quranReminder|Pengingat membaca|Reading reminder
sessionReminder|Pengingat target sesi|Session target reminders
prayerNotif|Notifikasi shalat|Prayer notifications
ramadanNotif|Pengingat imsak Ramadan|Ramadan imsak reminder
data|Data|Data
backup|Cadangkan data|Back up data
restore|Pulihkan cadangan|Restore backup
exportHistory|Ekspor riwayat (CSV)|Export history (CSV)
clearCache|Hapus unduhan audio|Delete downloaded audio
done|Berhasil|Done
failed|Gagal. Coba lagi.|That did not work. Try again.
badBackup|File itu bukan cadangan QURANLY.|That file is not a QURANLY backup.
about|Tentang|About
sources|Sumber data dan lisensi|Data sources and licences
ob1Title|Satu juz, satu hari|One juz, one day
ob1Body|Baca Al-Qur'an secara teratur, khatam dalam 30 hari, dengan pengingat shalat. Gratis, tanpa iklan, tanpa akun.|Read the Quran consistently, complete it in 30 days, with prayer reminders. Free, no ads, no account.
obLang|Pilih bahasa|Choose a language
obTheme|Pilih tampilan|Choose an appearance
obReady|Perjalanan Anda siap|Your journey is ready
obReadyBody|Semua pengaturan bisa diubah kapan saja di menu Lainnya.|You can change every setting later under More.
skip|Lewati|Skip
continueBtn|Lanjut|Continue
begin|Mulai|Begin
close|Tutup|Close
settingsBtn|Pengaturan|Settings
listen|Dengarkan|Listen
versesProgress|{done} dari {total} ayat|{done} of {total} verses
quranAudio|Al-Qur'an dan audio|Quran and audio
reminders|Pengingat|Reminders
dataBackup|Data dan cadangan|Data and backup
setGoal|Atur target khatam|Set your khatam goal
juzMap|Peta 30 juz|30 juz map
advanced|Pengaturan lanjutan|Advanced settings
preview|Dengarkan contoh|Play sample
permReady|Semua izin sudah siap|All permissions are ready
permNeeded|Izinkan agar azan tepat waktu|Allow these so the adhan is on time
readingView|Tampilan baca|Reading view
verseView|Per ayat|Verse by verse
moreActions|Pilihan lain|More options
todayPrayers|Shalat hari ini|Today's prayers
testSection|Coba azan|Try the adhan
"""
ID,EN={"@@locale":"id"},{"@@locale":"en"}
for line in T.strip().splitlines():
    k,i,e=line.split('|')
    ID[k]=i.replace("'","'"); EN[k]=e
    ph=re.findall(r'\{(\w+)\}',e)
    if ph: EN['@'+k]={"placeholders":{p:{"type":"Object"} for p in ph}}
json.dump(ID,open('lib/localization/app_id.arb','w'),ensure_ascii=False,indent=1)
json.dump(EN,open('lib/localization/app_en.arb','w'),ensure_ascii=False,indent=1)
print(len(EN))
