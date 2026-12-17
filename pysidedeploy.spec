[app]
title = fleshfetch
package.name = fleshfetch
package.domain = org.xtexecute
version = 1.5.0-android.1
project_dir = .
input_file = main.py
exec_directory = output
icon = dev.xtexecute.fleshfetch.png

[python]
packages = requests
android_packages = buildozer==1.6.0,cython==0.29.33

[qt]
qml_files = qml/MainAndroid.qml,qml/ClickPane.qml,qml/UpgradesPage.qml,qml/CratesPage.qml,qml/RebirthPage.qml,qml/GoalsPage.qml,qml/AchievementsPage.qml,qml/SavesPage.qml,qml/StatsPage.qml,qml/SettingsPage.qml,qml/ConsolePage.qml,qml/LeaderboardPage.qml,qml/ModPage.qml,qml/ModExtras.qml,qml/ModRow.qml,qml/CrateReel.qml,qml/FallingCrate.qml,qml/WorkshopScene.qml,qml/StreakLiquid.qml,qml/Theme.qml,qml/PixelButton.qml,qml/PixelField.qml,qml/PixelFrame.qml,qml/SectionTitle.qml,qml/LegacyControl.qml,qml/CurrencyFormat.js,qml/StableList.js
excluded_qml_plugins =
modules = Core,Gui,Qml,Quick,QuickControls2,Multimedia

[android]
wheel_pyside =
wheel_shiboken =
plugins = platforms_qtforandroid,multimedia,iconengines,imageformats,tls

[buildozer]
mode = release
recipe_dir =
jars_dir =
ndk_path =
sdk_path =
local_libs =
arch = aarch64
excluded_files = ui.py,ui_layout.py,gtk_compat.py,rendering.py,startup_splash.py,info_tui.py,build_windows.py,build_debian.py,package_source.py,restore_nuitka_payload.py,fleshfetch.py,save_ui.py,settings_ui.py,stats_ui.py,gameplay_ui.py
extra_include = assets,qml,default.conf,flesh.png,click.wav
