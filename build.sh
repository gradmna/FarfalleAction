#!/bin/sh
set -eu

clanger() {
	set -eu
	c="$1"
	f="$2"
	a="$3"
	shift 3
	! test -f "$a" || return 0
	hadClang=y
	"$c" -Iinc -fpack-struct "$@" -Xclang -ast-dump=json -fsyntax-only -ferror-limit=500 -target i386-linux-gnu "$f" > "$a" || {
		e=$?
		echo "one clang had a bad time :("
		rm -f "$a"
		return $e
	}
}

hadClang=n
clanger clang src/sdlDefs.c sdlDefs.c.ast -Wpedantic -Wall -Werror
for f in syobon/main.cpp syobon/loadg.cpp syobon/DxLib.cpp; do
	clanger clang++ "$f" "$(basename "$f")".ast -Wno-c++11-narrowing
done
test $hadClang = n || echo "all the clangs had a great time with the input :)"
true > clangAST.log # clear logs
lua src/clangAST.lua *.ast 2>&1 | tee -a clangAST.log # i'll catch lua errors myself then ig :/
# rm *.ast
