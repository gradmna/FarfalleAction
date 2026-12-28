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
	"$c" -Iinc -fpack-struct "$@" -Xclang -ast-dump=json -fsyntax-only -ferror-limit=500 -target i386-linux-gnu -mlong-double-64 "$f" > "$a" || {
		e=$?
		echo "one clang had a bad time :("
		rm -f "$a"
		return $e
	}
}

hadClang=n
true <<'COMMENT'
test -f sizes.json || {
	hadClang=y
	need="bool	char	short	int	long	long long	float	double	long double"
	inSizes=""
	while IFS= read -r s; do
		inSizes="$inSizes$(test "$inSizes" = "" || printf ",")sizeof($s)"
	done <<EOF
$(echo "$need" | tr "\t" "\n")
EOF
	clang -target i386-linux-gnu -mlong-double-64 -c -x c - -o sizes.elf <<EOF
#include <stdint.h>
#include <stddef.h>
#include <stdbool.h>

__attribute__((used, section(".sizeSz"))) uint8_t sizeSz = (uint8_t)(sizeof(size_t));
__attribute__((used, section(".sizes"))) size_t sizes[] = {$inSizes};
EOF
	objcopy -O binary --only-section=.sizeSz sizes.elf sizeSz.bin
	sizeT="$(echo "ibase=16; $(xxd -ps sizeSz.bin)" | bc)"
	rm sizeSz.bin
	objcopy -O binary --only-section=.sizes sizes.elf sizes.bin
	numAcc=""
	sizes=""
	while IFS= read -r b; do
		# echo "received byte: $b"
		numAcc="$numAcc$b"
		if [ "$(printf "$numAcc" | wc -c)" -eq "$(($sizeT * 2))" ]; then
			# echo "accumuluated one number: $numAcc"
			sizes="$(echo "ibase=16; $numAcc" | bc)$(test "$sizes" = "" || printf "\t")$sizes"
			numAcc=""
		fi
	done <<EOF
$(cat sizes.bin | xxd -c 1 -ps | tac)
EOF
	rm sizes.bin sizes.elf
	jq -cn "(\"$(printf "%s" "$need" | tr "\t" "\n" | sed -E "s/ (.)/\U\1/gi")\" | split(\"\n\")) as \$k | (\"$sizes\" | split(\"\t\") | map(tonumber)) as \$v | [\$k,\$v] | transpose | map({key: .[0], value: .[1]}) | from_entries" > sizes.json
}
COMMENT
clanger clang src/sdlDefs.c sdlDefs.c.ast -Wpedantic -Wall -Werror
for f in syobon/main.cpp syobon/loadg.cpp syobon/DxLib.cpp; do
	clanger clang++ "$f" "$(basename "$f")".ast -Wno-c++11-narrowing
done
test $hadClang = n || echo "all the clangs had a great time with their inputs :)"
true > clangAST.log # clear logs
lua src/clangAST.lua *.ast 2>&1 | tee -a clangAST.log # i'll catch lua errors myself then ig :/
# rm *.ast
