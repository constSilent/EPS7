# -*- mode: python ; coding: utf-8 -*-

block_cipher = None

a = Analysis(
    ['main.py'],
    pathex=[],
    binaries=[],
    datas=[
        ('images/*', 'images'),
        ('img/*', 'img'),
        ('sounds/*', 'sounds'),
        ('*.qml', '.'),
        ('windows/*.qml', 'windows'),
        ('popups/*.qml', 'popups'),
        ('EA/*', 'EA'),
        ('EA/evealert/*', 'EA/evealert'),
        ('EA/evealert/manager/*', 'EA/evealert/manager'),
        ('EA/evealert/menu/*', 'EA/evealert/menu'),
        ('EA/evealert/settings/*', 'EA/evealert/settings'),
        ('EA/evealert/tools/*', 'EA/evealert/tools'),
        ('EA/evealert/sound/*', 'EA/evealert/sound'),
        ('EA/evealert/img/*', 'EA/evealert/img'),
        ('utils/*', 'utils'),
        ('PluginDoDiscorda/*', 'PluginDoDiscorda'),
        ('*.db', '.'),
    ],
    hiddenimports=[
        'EA.evealert',
        'EA.evealert.manager.alertmanager',
        'EA.evealert.tools.windowscapture',
        'PySide6.QtCore',
        'PySide6.QtGui',
        'PySide6.QtWidgets',
        'PySide6.QtQml',
        'PySide6.QtNetwork',
        'PySide6.QtMultimedia',
        'PySide6.QtMultimediaWidgets',
    ],
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[],
    win_no_prefer_redirects=False,
    win_private_assemblies=False,
    cipher=block_cipher,
    noarchive=False,
)

pyz = PYZ(a.pure, a.zipped_data, cipher=block_cipher)

exe = EXE(
    pyz,
    a.scripts,
    [],
    exclude_binaries=True,
    name='main',
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,
    console=False,  # <- aplikacja okienkowa
    icon='images/eps.ico'
)

coll = COLLECT(
    exe,
    a.binaries,
    a.zipfiles,
    a.datas,
    strip=False,
    upx=True,
    upx_exclude=[],
    name='main'
)
