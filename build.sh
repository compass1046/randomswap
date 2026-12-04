#!/usr/bin/env bash
# Build script for the "randomswap" mod (NeoForge 1.21.1, Minecraft 1.21.1).
#
# Usage:
#   ./build.sh                      # compile + package into ./build
#   ./build.sh /path/to/mods        # compile + package + install into that mods folder
#
# Environment:
#   JAVA_HOME     JDK 21 root (default: javac on PATH)
#   MC_LIBRARIES  path to .minecraft/libraries (default: $HOME/.minecraft/libraries)
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$ROOT/src/main/java"
RES_DIR="$ROOT/src/main/resources"
OUT_DIR="${OUT_DIR:-$ROOT/build}"
CLASS_DIR="$OUT_DIR/classes"
STAGE_DIR="$OUT_DIR/stage"
JAR_NAME="randomswap-1.21.1-1.0.0.jar"

# ---------------------------------------------------------------- javac
if [ -n "${JAVA_HOME:-}" ] && [ -x "$JAVA_HOME/bin/javac" ]; then
    JAVAC="$JAVA_HOME/bin/javac"
    JAR="$JAVA_HOME/bin/jar"
else
    JAVAC="$(command -v javac || true)"
    JAR="$(command -v jar || true)"
fi
if [ -z "$JAVAC" ] || [ ! -x "$JAVAC" ]; then
    echo "javac not found. Install JDK 21, or set JAVA_HOME." >&2
    exit 1
fi
if [ -z "$JAR" ] || [ ! -x "$JAR" ]; then
    echo "jar tool not found. Install JDK 21, or set JAVA_HOME." >&2
    exit 1
fi

# ------------------------------------------------------------ libraries
LIBS="${MC_LIBRARIES:-$HOME/.minecraft/libraries}"
if [ ! -d "$LIBS" ]; then
    echo "Minecraft libraries folder not found: $LIBS" >&2
    echo "Set MC_LIBRARIES to your .minecraft/libraries path." >&2
    exit 1
fi

# Compile classpath: NeoForge 21.1.268 / Minecraft 1.21.1 dev jars.
# Keep the versions in sync with your local NeoForge installation.
CP_JARS=(
    "net/neoforged/neoforge/21.1.268/neoforge-21.1.268-client.jar"
    "net/minecraft/client/1.21.1-20240808.144430/client-1.21.1-20240808.144430-srg.jar"
    "net/neoforged/neoforge/21.1.268/neoforge-21.1.268-universal.jar"
    "net/neoforged/fancymodloader/loader/4.0.45/loader-4.0.45.jar"
    "net/neoforged/bus/8.0.2/bus-8.0.2.jar"
    "net/fabricmc/sponge-mixin/0.16.4+mixin.0.8.7/sponge-mixin-0.16.4+mixin.0.8.7.jar"
    "org/slf4j/slf4j-api/2.0.16/slf4j-api-2.0.16.jar"
    "net/neoforged/mergetool/2.0.0/mergetool-2.0.0-api.jar"
    "com/mojang/authlib/6.0.54/authlib-6.0.54.jar"
    "com/mojang/brigadier/1.3.10/brigadier-1.3.10.jar"
    "com/mojang/datafixerupper/8.0.16/datafixerupper-8.0.16.jar"
    "io/netty/netty-buffer/4.1.97.Final/netty-buffer-4.1.97.Final.jar"
    "io/netty/netty-common/4.1.97.Final/netty-common-4.1.97.Final.jar"
    "org/lwjgl/lwjgl/3.3.3/lwjgl-3.3.3.jar"
    "org/lwjgl/lwjgl-glfw/3.3.3/lwjgl-glfw-3.3.3.jar"
)
CP=""
for rel in "${CP_JARS[@]}"; do
    jar_path="$LIBS/$rel"
    if [ ! -f "$jar_path" ]; then
        echo "missing classpath jar: $jar_path" >&2
        exit 1
    fi
    CP="${CP:+$CP:}$jar_path"
done

# -------------------------------------------------------------- compile
rm -rf "$CLASS_DIR" "$STAGE_DIR"
mkdir -p "$CLASS_DIR" "$STAGE_DIR"

mapfile -t SOURCES < <(find "$SRC_DIR" -name '*.java' -type f)
echo "compiling ${#SOURCES[@]} sources"
"$JAVAC" --release 21 -encoding UTF-8 -proc:none -nowarn -cp "$CP" -d "$CLASS_DIR" "${SOURCES[@]}"

# --------------------------------------------------------------- package
cp -R "$CLASS_DIR/." "$STAGE_DIR/"
cp -R "$RES_DIR/." "$STAGE_DIR/"
# `jar` writes entries with '/' separators, which is what NeoForge expects.
"$JAR" --create --file "$OUT_DIR/$JAR_NAME" -C "$STAGE_DIR" .
echo "built $OUT_DIR/$JAR_NAME ($(du -h "$OUT_DIR/$JAR_NAME" | cut -f1))"

# --------------------------------------------------------------- install
if [ "${1:-}" != "" ]; then
    if [ ! -d "$1" ]; then
        echo "mods dir does not exist: $1" >&2
        exit 1
    fi
    cp -f "$OUT_DIR/$JAR_NAME" "$1/$JAR_NAME"
    echo "installed to $1/$JAR_NAME"
fi