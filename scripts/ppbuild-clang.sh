#!/bin/bash
#Скрипт сборки пси+ под msys2/clang64

#CONSTANTS/КОНСТАНТЫ
home=c:/build # рабочий каталог
msys_dir=${home}/msys64/clang64
installer_script=${home}/kukuruzo/scripts/msvc_psi_plus/psi-plus-setup-clang64.nsi
nsis_compiler="c:/Program Files (x86)/NSIS/makensis.exe"
#guthub repositories
psi_im_prefix="https://github.com/psi-im"
psi_plus_prefix="https://github.com/psi-plus"
psi_url="${psi_im_prefix}/psi.git"
psi_plus_url="${psi_plus_prefix}/main.git"
plugins_url="${psi_im_prefix}/plugins.git"
langs_url="${psi_plus_prefix}/psi-plus-l10n.git"
snapshots_url="${psi_plus_prefix}/psi-plus-snapshots.git"
psimedia_url="${psi_im_prefix}/psimedia.git"
resources_url="${psi_im_prefix}/resources.git"
def_prefix="${home}/Installer" #префикс для сборки пси+
#
#DEFAULT OPTIONS/ОПЦИИ ПО УМОЛЧАНИЮ
spell_flag="-DUSE_ENCHANT=OFF -DUSE_HUNSPELL=ON -DUSE_ASPELL=OFF"
spellchek_engine="hunspell"
plugins_flags="-DBUILD_DEMO=OFF -DPSIMEDIA_BUILD_TESTS=OFF -DQCA_OTR_BUILD_TESTS=OFF -DQCA_OTR_BUILD_LIBOTR_INTEROP_TESTS=OFF"
defualt_qt_ver=6
use_plugins="*"
build_psi_plus="ON"
let cpu_count=$(grep -c ^processor /proc/cpuinfo)
clear_tmp_on_exit=1
is_build_all=0
is_install_deps=0
is_install=0
is_devmode=0
#
#COLORS
red="\e[0;31m"
green="\e[0;32m"
nocolor="\x1B[0m"
pink="\x1B[01;91m"
yellow="\x1B[01;93m"
blue="\x1B[01;94m"

# VARIABLES/ПЕРЕМЕННЫЕ
# каталог где будут лежать скачанные исходники
githubdir=${home}/github
# значение переменной psimaindir по умолчанию
default_psimaindir=${githubdir}/psi
# список плагинов для сборки через ";" (otrplugin;cleanerplugin и.т.д.)
DEF_PLUG_LIST="ALL"
# тип сборки плагинов
# Release | Debug | RelWithDebInfo
DEF_CMAKE_BUILD_TYPE="Release"
# default cmake FLAGS
DEF_CMAKE_FLAGS="-DUSE_QT6=ON -DQT_DEFAULT_MAJOR_VERSION=${defualt_qt_ver} -DBUILD_TESTING=OFF"

psimaindir=${default_psimaindir} #инициализация переменной
upstream_src=${psimaindir}/psi #репозиторий Psi
plugins_src=${psimaindir}/plugins
langs_src=${psimaindir}/langs
psimedia_src=${psimaindir}/psimedia
resources_src=${psimaindir}/resources
tmp_dir=${home}/ppbuild #временный каталог для подготовки и сборки
workdir=${tmp_dir}/worksrc
builddir=${tmp_dir}/build
inst_path=${def_prefix} #только для пакетирования
logdir=${home}/logs
#

# Скачивание репозитория
fetch_url ()
{
  local last_dir=$(pwd)
  local fetch_dir=""
  local f_url=""
  local fetch_log=${psimaindir}/fetch.log
  if [ ! -z "$2" ]; then
    fetch_dir=$2
  fi
  if [ ! -z "$1" ]; then
    f_url=$1
    if [ "$(ls -A ${fetch_dir})" ]; then
      cd ${fetch_dir}
      git reset --hard
      git pull
      git submodule update --init --recursive
      cd ${last_dir}
    else
      git clone ${f_url} ${fetch_dir}
      cd ${fetch_dir}
      git submodule update --init --recursive
      cd ${last_dir}
    fi
  fi
}

# Скачивание исходников
fetch_all ()
{
  check_dir ${upstream_src}
  check_dir ${plugins_src}
  check_dir ${langs_src}
  check_dir ${psimedia_src}
  check_dir ${resources_src}
  fetch_url ${psi_url} ${upstream_src}
  fetch_url ${plugins_url} ${plugins_src}
  fetch_url ${langs_url} ${langs_src}
  fetch_url ${psimedia_url} ${psimedia_src}
  fetch_url ${resources_url} ${resources_src}
}

# Выход
quit ()
{
  clean_tmp_dirs
  exit 0
}

#Выход с ошибкой
die() { echo -e "$@"; exit 1; }

check_dir ()
{
  if [ ! -z "$1" ]; then
    if [ ! -d "$1" ]; then
      mkdir -pv "$1"
    fi
  fi
}

#Получение версии пси+
get_psi_plus_version()
{
  local psi_tag=$(cd ${upstream_src} ; git describe --tags --abbrev=0 --exclude "windows-sdk-*" --exclude "updates*")
  local psi_num=$(cd ${upstream_src} ; git rev-list --count "${psi_tag}..HEAD")
  local psi_rev=$(cd ${upstream_src} ; git rev-parse --short HEAD)
  local sum_commit=${psi_num}
  local rev_date_list=$(cd ${upstream_src} ; git log -n1 --date=short --pretty=format:'%ad')
  local rev_date=$(echo "${rev_date_list}" | sort -r | head -n1)
  psi_package_version="${psi_tag}.${sum_commit}"
  psi_plus_version="${psi_tag}.${sum_commit} (${rev_date}, ${psi_rev})"

  echo "SHORT_VERSION = $psi_package_version"
  echo "LONG_VERSION = $psi_plus_version"
}

#Подготовка исходников и обновление подмодулей
prepare_psi_src ()
{
  if [ ! -z "$1" ]; then
    git checkout-index -a -f --prefix="$1/"
    if [ ! -z "$(git submodule status --recursive)" ]; then
      git submodule foreach --recursive 'git checkout-index -a -f --prefix='$1'/$displaypath/'
    fi
  fi
}

clean_tmp_dirs()
{
  if [ -d "${tmp_dir}" ] && [ ${clear_tmp_on_exit} -eq 1 ]; then
    rm -rfv ${tmp_dir}
  fi
}

#Подготовка каталога сборки
prepare_workspace ()
{
  local last_dir=$(pwd)
  echo "Deleting ${workdir}"
  clean_tmp_dirs
  check_dir ${workdir}
  cd ${upstream_src}
  prepare_psi_src ${workdir}
  cd ${psimaindir}/plugins && prepare_psi_src ${workdir}/plugins
  cd ${psimaindir}/psimedia && prepare_psi_src ${workdir}/plugins/generic/psimedia
  check_dir ${workdir}/translations
  if [ -d "${psimaindir}/langs/translations" ]; then
    cp -a ${psimaindir}/langs/translations/*.ts ${workdir}/translations/
  fi
  if [ -d "${buildpsi}/resources/skins" ]; then
    check_dir ${workdir}/skins
    cp -a ${psimaindir}/resources/skins/* ${workdir}/skins/
  fi
  cd ${workdir}
  get_psi_plus_version
  cd ${psiplus_src}
  echo $psi_plus_version > ${workdir}/\.version
}

prepare_src ()
{
  fetch_all
  prepare_workspace
}

#Очистка каталога сборки
prepare_builddir ()
{
  if [ ! -z $1 ]; then
    local clean_dir=$1
    check_dir ${clean_dir}
    if [ -f "${clean_dir}/CMakeCache.txt" ]; then
      cd ${clean_dir}
      rm -rf ${clean_dir}/*
    fi
  fi
}

create_qca3_pkgbuild ()
{
  local PKGBUILD_file="${tmp_dir}/PKGBUILD"
  cat <<'EOF' > "${PKGBUILD_file}"
pkgname=mingw-w64-clang-x86_64-qca3-git
_pkgname=qca3
pkgver=3.5.0.r4.gcec99ab2
pkgrel=1
pkgdesc="Qt Cryptographic Architecture fork, Qt 6 build"
arch=('any')
url="https://github.com/psi-im/qca"
license=('LGPL-2.1-or-later')
makedepends=(
  'git'
  'mingw-w64-clang-x86_64-cmake'
  'mingw-w64-clang-x86_64-ninja'
  'mingw-w64-clang-x86_64-qt6-base'
)
depends=(
  'mingw-w64-clang-x86_64-qt6-base'
)
source=("git+https://github.com/psi-im/qca.git")
sha256sums=('SKIP')
provides=('mingw-w64-clang-x86_64-qca3')
conflicts=('mingw-w64-clang-x86_64-qca3')

pkgver() {
  cd "$srcdir/qca"
  git describe --tags --long | sed -E 's/^v//; s/-([0-9]+)-g/\.r\1.g/'
}

build() {
  MSYS2_ARG_CONV_EXCL="-DCMAKE_INSTALL_PREFIX=;DQC_CERTSTORE_PATH=" \
  ${MINGW_PREFIX}/bin/cmake -S "$srcdir/qca" -B "$srcdir/build-debug" -G Ninja \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_INSTALL_PREFIX=${MINGW_PREFIX} \
    -DCMAKE_C_COMPILER="${MINGW_PREFIX}/bin/clang.exe" \
    -DCMAKE_CXX_COMPILER="${MINGW_PREFIX}/bin/clang++.exe" \
    -DBUILD_WITH_QT6=ON \
    -DBUILD_TESTS=OFF \
    -DBUILD_TOOLS=ON \
    -DQCA_SYSTEMSTORE_PATH=../etc/ssl/certs/ca-bundle.crt \
    -DUSE_RELATIVE_PATHS=ON \
    -DQCA_VERSION="${pkgver%%.r*}"
  ${MINGW_PREFIX}/bin/cmake --build "$srcdir/build-debug"

  MSYS2_ARG_CONV_EXCL="-DCMAKE_INSTALL_PREFIX=;DQC_CERTSTORE_PATH=" \
  ${MINGW_PREFIX}/bin/cmake -S "$srcdir/qca" -B "$srcdir/build-release" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=${MINGW_PREFIX} \
    -DCMAKE_C_COMPILER="${MINGW_PREFIX}/bin/clang.exe" \
    -DCMAKE_CXX_COMPILER="${MINGW_PREFIX}/bin/clang++.exe" \
    -DBUILD_WITH_QT6=ON \
    -DBUILD_TESTS=OFF \
    -DBUILD_TOOLS=ON \
    -DQCA_SYSTEMSTORE_PATH=../etc/ssl/certs/ca-bundle.crt \
    -DUSE_RELATIVE_PATHS=ON \
    -DQCA_VERSION="${pkgver%%.r*}"
  ${MINGW_PREFIX}/bin/cmake --build "$srcdir/build-release"
}

package() {
  DESTDIR="${pkgdir}" ${MINGW_PREFIX}/bin/cmake --install "$srcdir/build-debug"
  DESTDIR="${pkgdir}" ${MINGW_PREFIX}/bin/cmake --install "$srcdir/build-release"
}

post_install() {
  local _real_prefix=/clang64
  local _prefix=$(cygpath -wm ${_real_prefix})
  for f in ${_real_prefix}/lib/cmake/Qca3-qt6/*.cmake; do
    sed -s "s|${_real_prefix}|${_prefix}|g" -i ${f}
  done
}

post_upgrade() {
  post_install
}
EOF
}

compile_qca3 ()
{
  if [ ! -d "${workdir}" ]; then
    prepare_src
  fi
  create_qca3_pkgbuild
  curd=$(pwd)
  cd ${tmp_dir}
  makepkg -ifCs
}

#Сборка исходников CMake-ом
compile_psiplus ()
{
  curd=$(pwd)
  if [ ! -d "${workdir}" ]; then
    prepare_src
  fi
  cd ${workdir}
  local buildlog=${logdir}/psiplus-build.log
  echo "***Build started***">${buildlog}
  local bld_dir=${builddir}
  prepare_builddir ${bld_dir}
  flags="${DEF_CMAKE_FLAGS} -DPSI_PLUS=${build_psi_plus} -DCMAKE_BUILD_TYPE=${DEF_CMAKE_BUILD_TYPE} -DBUNDLED_IRIS=ON -DIRIS_BUNDLED_QCA=OFF ${spell_flag}"
  flags="${flags} -DCMAKE_C_COMPILER=${msys_dir}/bin/clang.exe -DCMAKE_CXX_COMPILER=${msys_dir}/bin/clang++.exe -DCMAKE_PREFIX_PATH=${msys_dir}"
  flags="${flags} -DUSE_CCACHE=ON -DPLUGINS_NO_DEBUG=ON"
  if [ "${is_install}" -eq 1 ]; then
    flags="${flags} -DCMAKE_INSTALL_PREFIX=${def_prefix}"
  fi
  if [ "${is_devmode}" -eq 1 ]; then
    flags="${flags} -DDEV_MODE=ON"
  else
    flags="${flags} -DPRODUCTION=ON"
  fi
  if [ "${is_build_all}" -eq 1 ]; then
    flags="${flags} -DENABLE_PLUGINS=ON -DBUILD_PSIMEDIA=ON -DBUILD_DEV_PLUGINS=ON ${plugins_flags}"
  fi
  cd ${bld_dir}
  echo "--Starting cmake 
  cmake ${flags} ${workdir}">>${buildlog}
  cmake ${flags} ${workdir} 2>>${buildlog} &&
  echo "--Starting psi-plus compilation">>${buildlog} &&
  cmake --build . --target all --parallel ${cpu_count} 2>>${buildlog} || die "${red}There were errors. Open ${buildpsi}/build.log to see${nocolor}"
  if [ "${is_install}" -eq 1 ]; then
    cmake --build . --target install  2>>${buildlog} || die "${red}There were errors. Open ${buildlog} to see${nocolor}"
  fi
  if [ "${is_devmode}" -eq 1 ]; then
    cmake --build . --target prepare-bin prepare-bin-libs windeploy
  fi
  echo "***Build finished***">>${buildlog}
  if [ "${is_build_all}" -eq 1 ] && [ "${is_install_deps}" -eq 1 ]; then
    cmake --build . --target install-deps #install dependencies
  fi
  cd ${curd}
}

#Сборка плагинов утилитой cmake
compile_plugins ()
{
  echo_done() {
    echo " "
    echo "********************************"
    echo "Plugins installed succesfully!!!"
    echo "into ${p_inst_path}"
    echo "********************************"
    echo " "
  }
  curd=$(pwd)
  if [ ! -d "${workdir}" ]; then
    prepare_src
  fi
  local b_dir=${builddir}/plugins
  prepare_builddir ${b_dir}
  local buildlog=${logdir}/plugins-build.log
  echo "***Build started***">${buildlog}
  cd ${b_dir}
  plug_cmake_flags="${DEF_CMAKE_FLAGS} -DONLY_PLUGINS=ON ${plugins_flags} -DCMAKE_BUILD_TYPE=${DEF_CMAKE_BUILD_TYPE} -DBUILD_PLUGINS=${DEF_PLUG_LIST} -DBUILD_DEV_PLUGINS=ON -DBUILD_PSIMEDIA=ON"
  if [ "${is_install}" -eq 1 ]; then
    plug_cmake_flags="${plug_cmake_flags} -DCMAKE_INSTALL_PREFIX=${def_prefix}"
  fi  
  echo " "; echo "Build psi+ plugins using CMAKE started..."; echo " "
  echo -e "${plug_cmake_flags}" >> ${buildlog}
  cmake ${plug_cmake_flags} ${workdir} 2>>${buildlog} &&
  cmake --build . --target all --parallel ${cpu_count} 2>>${buildlog} && echo_done || die "${red}There were errors. Open ${buildpsi}/build.log to see${nocolor}"
  if [ "${is_install}" -eq 1 ]; then
    cmake --build . --target install && echo_done
  fi
  cd ${curd}
}

build_all ()
{
  is_build_all=0
  is_install_deps=0
  is_install=1
  is_devmode=0
  compile_psiplus
  compile_plugins
}

build_all_deploy()
{
  is_build_all=1
  is_install_deps=0
  is_devmode=1
  is_install=0
  compile_psiplus
}

build_plugins ()
{
  is_install=1
  compile_plugins
}

create_installer ()
{
  "${nsis_compiler}" ${installer_script}
}

create_bundle ()
{
  build_all
  create_installer
}

prepare_msys2_deps ()
{
  # Update packages
  pacman -Syu
  # Needed packages
  pkgs=(
base
base-devel
clang
cmake
filesystem
mingw-w64-clang-x86_64-ccache
mingw-w64-clang-x86_64-clang
mingw-w64-clang-x86_64-cmake
mingw-w64-clang-x86_64-cppwinrt
mingw-w64-clang-x86_64-git
mingw-w64-clang-x86_64-gst-plugins-bad
mingw-w64-clang-x86_64-gst-plugins-good
mingw-w64-clang-x86_64-hunspell
mingw-w64-clang-x86_64-libomemo-c
mingw-w64-clang-x86_64-libsrtp
mingw-w64-clang-x86_64-lldb
mingw-w64-clang-x86_64-ninja
mingw-w64-clang-x86_64-ntldd
mingw-w64-clang-x86_64-openssl
mingw-w64-clang-x86_64-qt6-base
mingw-w64-clang-x86_64-qt6-declarative
mingw-w64-clang-x86_64-qt6-doc
mingw-w64-clang-x86_64-qt6-imageformats
mingw-w64-clang-x86_64-qt6-multimedia
mingw-w64-clang-x86_64-qt6-positioning
mingw-w64-clang-x86_64-qt6-serialport
mingw-w64-clang-x86_64-qt6-svg
mingw-w64-clang-x86_64-qt6-tools
mingw-w64-clang-x86_64-qt6-translations
mingw-w64-clang-x86_64-qtkeychain
mingw-w64-clang-x86_64-usrsctp
mingw-w64-clang-x86_64-zlib
msys2-runtime
ninja
  )
  missing=()
  # Check and install
  for pkg in "${pkgs[@]}"; do
    if ! pacman -Qi "$pkg" &>/dev/null; then
        missing+=("$pkg")
    fi
  done

  if ((${#missing[@]} > 0)); then
    echo "Устанавливаю: ${missing[*]}"
    pacman -S --needed "${missing[@]}"
  else
    echo "Все пакеты уже установлены"
  fi
}

#Вывод меню
print_menu ()
{
  echo -e "${blue}Choose action TODO!${nocolor}
${pink}[1]${nocolor} - Download All needed source files to build psi+
${pink}[2]${nocolor} - Prepare psi+ sources
${pink}[3]${nocolor} - Build and install QCA3 library
${pink}[4]${nocolor} - Build psi+ binary
${pink}[5]${nocolor} - Build psi+ plugins
${pink}[6]${nocolor} - Build all needed to create installer
${pink}[7]${nocolor} - Create installer
${pink}[8]${nocolor} - Create Psi+ bundle
${pink}[9]${nocolor} - Build all files for deploy
${pink}[0]${nocolor} - Exit"
}

#Обработка команд
choose_action ()
{
  read vibor
  case ${vibor} in
    "1" ) fetch_all;;
    "2" ) prepare_src;;
    "3" ) compile_qca3;;
    "4" ) compile_psiplus;;
    "5" ) build_plugins;;
    "6" ) build_all;;
    "7" ) create_installer;;
    "8" ) create_bundle;;
    "9" ) build_all_deploy;;
    "pd" ) prepare_msys2_deps;;
    "0" ) quit;;
  esac
}

clear
#Цикл меню
while true; do
  print_menu
  choose_action
done
exit 0
