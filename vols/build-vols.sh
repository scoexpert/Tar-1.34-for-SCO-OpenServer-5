#!/bin/sh
# Build the VOLs distribution for GNU tar 1.34 on SCO OpenServer 5.
#
# Runs ON THE SCO BOX, where CDMT lives. It needs the release tarball,
# prebuilt/tar-1.34-sco.tar.gz, which is gitignored and comes from the
# releases page.
#
# It also needs mkvol.sh, the wrapper that drives CDMT. Point $MKVOL at it, or
# leave it on the default path below.
#
#   MKVOL=/u1/mkvol.sh sh vols/build-vols.sh
#
# Output: $OUT/archives/TAPE/VOL.000.00{0,1,2}, which are the three files the
# release ships inside tar-1.34-vols.tar.gz.
#
# Written for the original Bourne shell: backticks, no $(...).

# Root's umask on the build box is 0077, and a non-login shell never reads
# /etc/profile, where SCO sets it to 022. Anything built and tarred here comes
# out unreadable to every user but root unless this is set.
umask 022

VERSION=1.34
CODE=TAR
VENDOR=Scoexpert

MKVOL=${MKVOL:-/u1/mkvol.sh}
OUT=${OUT:-/u1/vols/$CODE}
STAGE=${STAGE:-/u1/stage/tar}

# repo root, from this script's location
here=`dirname $0`
REPO=`cd $here/.. && pwd`

[ -f "$MKVOL" ] || { echo "build-vols.sh: no mkvol.sh at $MKVOL (set \$MKVOL)" >&2; exit 1; }
TARBALL=$REPO/prebuilt/tar-1.34-sco.tar.gz
[ -f "$TARBALL" ] || { echo "build-vols.sh: $TARBALL missing" >&2; exit 1; }

# Stage the component root. The layout here is what ends up under
# /opt/K/$VENDOR/$CODE/$VERSION/ on the installed system.
#
# The binary is renamed to gtar. OpenServer has its own /bin/tar that the boot
# scripts and custom itself rely on, so ours is reached by a different name,
# which is what this port's manual install does by hand and what every other
# port's documentation refers to. Naming it in the tree rather than rewriting
# the export path keeps one concept instead of two.
rm -rf $STAGE $STAGE.export
mkdir -p `dirname $STAGE`
cd `dirname $STAGE` || exit 1
gzip -dc $TARBALL | tar xf - || { echo "build-vols.sh: unpack failed" >&2; exit 1; }
mv install `basename $STAGE`
cd $STAGE || exit 1
mv bin/tar bin/gtar

# tar installs an empty man8 for rmt, which it does not build here.
rmdir share/man/man8 2>/dev/null

# The binary and its manual page are public. The info files are deliberately
# not: share/info/dir is a shared index, and exporting it would put
# /usr/local/share/info/dir under this package's ownership, to collide with
# the next package that ships one. They are still installed under the
# component root and readable with info -f.
cat > $STAGE.export <<EOF
./bin/gtar
./share/man/man1/tar.1
EOF

/bin/sh $MKVOL \
	-c $CODE \
	-V $VERSION \
	-v $VENDOR \
	-t $STAGE \
	-e $STAGE.export \
	-o $OUT \
	-D tar \
	-d "Scoexpert GNU tar, reads .tar.gz and .tar.bz2"
