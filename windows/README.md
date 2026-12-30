I2Pd Browser Portable builder for Windows
=====
This is a script-based builder of I2Pd Browser Portable

Firefox version
-----
* Windows 10 and newer: Firefox 153 ESR
* Windows 7, 8 and 8.1: Firefox 115 ESR, the last branch supporting these systems

Browser language
-----
Russian if the regional format of the current Windows user is Russian, otherwise English (US).

How to use
-----
1. Build pre-configured Firefox using script `build.cmd` from `build` folder
2. Run bundle by executing `StartI2PdBrowser.bat`

Links to software used for building i2pdbrowser
-----
* 7z: http://7-zip.org/
* Curl: https://winampplugins.co.uk/curl/
* CA Root Certificates: https://raw.githubusercontent.com/bagder/ca-bundle/master/ca-bundle.crt
* sed: http://unxutils.sourceforge.net/
* Firefox Portable launcher: https://portableapps.com/apps/internet/firefox-portable-esr

SHA512SUMS created with `find * -type f -print0 | xargs -0 -i sha512sum {}` command