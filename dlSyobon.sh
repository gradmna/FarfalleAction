#!/bin/sh
set -eu
! test -d syobon || {
	"$(which printf)" "to redownload syobon, please delete the entire \x1b[3msyobon\x1b[0m folder\n" 1>&2
	exit 1
}
mkdir -p syobon
wget -O syobon.tar.gz https://sourceforge.net/projects/opensyobon/files/src/SyobonAction_rc2_src.tar.gz/download
tar -xf syobon.tar.gz -C syobon --strip-components=1
rm syobon.tar.gz
