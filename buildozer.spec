[app]
title = fleshfetch
package.name = fleshfetch
package.domain = org.xtexecute
source.dir = .
source.include_exts = py,png,jpg,kv,atlas,qml,js,wav,conf,qsb,frag,glsl
version = 1.5.0-android.1
requirements = python3,shiboken6,PySide6,requests
orientation = portrait
fullscreen = 0
android.archs = arm64-v8a
android.allow_backup = True
android.api = 35
android.minapi = 28
android.ndk_api = 28
android.no-byte-compile-python = True
p4a.bootstrap = qt
p4a.local_recipes = ./deployment/recipes
p4a.hook = packaging/android/p4a_hook.py
p4a.branch = master
p4a.commit = 58d21141f17c889bf8585f5665921d72028f8831
android.permissions = android.permission.INTERNET, android.permission.ACCESS_NETWORK_STATE
android.add_jars = ./deployment/jar/PySide6/jar/Qt6AndroidNetwork.jar,./deployment/jar/PySide6/jar/Qt6AndroidNetworkInformationBackend.jar,./deployment/jar/PySide6/jar/Qt6AndroidBindings.jar,./deployment/jar/PySide6/jar/Qt6AndroidQuick.jar,./deployment/jar/PySide6/jar/Qt6AndroidMultimedia.jar,./deployment/jar/PySide6/jar/Qt6Android.jar
p4a.extra_args = --qt-libs=Core,Gui,Concurrent,Network,Multimedia,Qml,OpenGL,Quick,QuickControls2,Widgets --load-local-libs=plugins_platforms_qtforandroid,plugins_multimedia_ffmpegmediaplugin,Qt6FFmpegStub-ssl,Qt6FFmpegStub-crypto,plugins_multimedia_androidmediaplugin --init-classes=
icon.filename = ./dev.xtexecute.fleshfetch.png

source.exclude_dirs = deployment,.buildozer,__pycache__,bin,output,packaging,docs,example_mods,mods,tests,tools
source.exclude_patterns = ui.py,ui_layout.py,gtk_compat.py,rendering.py,startup_splash.py,info_tui.py,build_windows.py,build_debian.py,package_source.py,restore_nuitka_payload.py,fleshfetch.py,save_ui.py,settings_ui.py,stats_ui.py,gameplay_ui.py
android.numeric_version = 102810501
android.release_artifact = apk
[buildozer]
log_level = 2
warn_on_root = 1
bin_dir = ./bin
