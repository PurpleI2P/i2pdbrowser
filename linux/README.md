I2Pd Browser Portable builder for Linux
=====
This is a script-based builder of I2Pd Browser Portable

What works now
-----
* Auto detecting system language
* Auto detecting architecture
* Pre-configuring Firefox to use with I2Pd
* Auto downloading NoScript extension

Requirements
-----
* x86_64 or aarch64 system (Mozilla does not build Firefox 153 for 32-bit Linux)
* `curl`, `tar`, `xz`, `screen`
* `i2pd` installed from your distribution or from [releases](https://github.com/PurpleI2P/i2pd/releases)

How to use
-----
1. Build pre-configured Firefox using script `./build` from `build` folder
2. Run I2Pd by executing `./i2pd` from `i2pd` folder
3. Run Firefox by executing `./start-i2pd-browser.desktop`

Additional info
-----
`./i2pd` from `i2pd` folder starts a screen session with i2pd in it.
It does nothing if HTTP proxy on `127.0.0.1:4444` is already running, for example as a system service.
Script `./build` copies the i2pd configuration to `i2pd` folder. When run again, it updates certificates and keeps configs you have changed.
Installed i2pd uses its own `~/.i2pd` directory. To use the configuration from `i2pd` folder,
place a binary built for your system there as `i2pd-x86_64` or `i2pd-aarch64`.

To stop the i2pd router you can use the commands `Start graceful shutdown` or `Force shutdown`
from i2pd webconsole page `http://127.0.0.1:7070/?page=commands`

SHA512SUMS created with `find * -type f -print0 | xargs -0 -i sha512sum {}` command
