#!/bin/bash
# Build the unsigned simulator app and save screenshots.
# Today, the solar-term detail, the month, about, and the widgets use 2026-06-21 (夏至).
# The festival screen uses 2026-02-17 (春节). chuxi.png is 2026-02-16 (除夕).
# dongzhi.png is 2026-12-22. between.png is 2026-12-25, between 冬至 and 小寒.
# month.png is the month header closed. month-year-menu.png and month-month-menu.png
# open those menus. month-2035-08.png jumps to August 2035 and shows 回到今天.
# dark-*.png are taken with the simulator in Dark Mode. The app stays on rice paper:
# 北方小年 2027-01-30, 大雪 2026-12-07, the interval day 2026-12-05, the month, and the widgets.
# *-cn.png and phone69-*.png use the mainland holiday region. CI simulators default to US,
# so those shots write suishi.holidayRegionPreference=mainland and launch with zh_CN.
# ipad-month-cn.png and month-cn.png are February 2027. ipad-month-cn-oct.png is October 2027.
# phone69-home.png is 2026-06-21. phone69-between.png is 2026-12-25.
# phone69-lichun.png and ipad-lichun.png are 2026-02-04 立春.
# phone69-chuxi.png and ipad-chuxi.png are 2026-02-16 除夕.
# phone69-between.png and ipad-between.png are 2026-12-25, 冬至后第 3 天, 农历冬月十七.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "xcodegen is not installed. On the runner: brew install xcodegen" >&2
  exit 1
fi

xcodegen generate

PHONE="$(python3 scripts/select-simulator.py phone)"
SE="$(python3 scripts/select-simulator.py se)"
MAX="$(python3 scripts/select-simulator.py max)"
IPAD="$(python3 scripts/select-simulator.py ipad)"
PHONE69="$(python3 scripts/select-simulator.py phone69)"
IPAD13="$(python3 scripts/select-simulator.py ipad13)"
echo "Simulators phone=${PHONE} se=${SE} max=${MAX} ipad=${IPAD} phone69=${PHONE69} ipad13=${IPAD13}"
UDID="${PHONE}"

DERIVED="${ROOT}/build/DerivedData"
xcodebuild build \
  -project Suishi.xcodeproj \
  -scheme Suishi \
  -configuration Debug \
  -destination "platform=iOS Simulator,id=${UDID}" \
  -destination-timeout 180 \
  -derivedDataPath "${DERIVED}" \
  -skipMacroValidation \
  -skipPackagePluginValidation \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY=""

APP="$(find "${DERIVED}/Build/Products" -type d -name "Suishi.app" -path "*iphonesimulator*" -print -quit)"
if [ -z "${APP}" ]; then
  echo "Suishi.app was not produced." >&2
  exit 1
fi
echo "App: ${APP}"

WIDGET="$(find "${APP}/PlugIns" -type d -name "SuishiWidget.appex" -print -quit)"
if [ -z "${WIDGET}" ]; then
  echo "SuishiWidget.appex was not embedded." >&2
  exit 1
fi
app_count="$(find "${APP}/Illustrations" -name '*.jpg' | wc -l | tr -d ' ')"
widget_count="$(find "${WIDGET}/Illustrations" -name '*.jpg' | wc -l | tr -d ' ')"
app_bytes="$(find "${APP}/Illustrations" -name '*.jpg' -exec stat -f%z {} + | awk '{s+=$1} END {print s}')"
widget_bytes="$(find "${WIDGET}/Illustrations" -name '*.jpg' -exec stat -f%z {} + | awk '{s+=$1} END {print s}')"
echo "Illustrations app=${app_count} (${app_bytes} bytes) widget=${widget_count} (${widget_bytes} bytes)"
if [ "${app_count}" -ne 35 ] || [ "${widget_count}" -ne 35 ]; then
  echo "Expected 35 JPEG plates in the app and the widget." >&2
  exit 1
fi
if [ "${widget_bytes}" -ge "${app_bytes}" ]; then
  echo "Widget plates should be the downsampled copies." >&2
  exit 1
fi
if [ ! -f "${APP}/Illustrations/placeholder.png" ] || [ ! -f "${WIDGET}/Illustrations/placeholder.png" ]; then
  echo "placeholder.png is missing from the app or the widget." >&2
  exit 1
fi

mkdir -p "${ROOT}/screenshots"

# Extra launch arguments for the mainland store shots. Empty for the existing set.
LAUNCH_LOCALE_ARGS=()

prepare_simulator() {
  local udid="$1"
  xcrun simctl boot "${udid}" || true
  xcrun simctl bootstatus "${udid}" -b
  xcrun simctl install "${udid}" "${APP}"
  xcrun simctl status_bar "${udid}" override \
    --time "9:41" \
    --batteryState charged \
    --batteryLevel 100 \
    --cellularMode active \
    --cellularBars 4 \
    --wifiMode active \
    --wifiBars 3 || true
}

# CI 模拟器地区是美国。商店图要显示中国大陆，所以写 HolidaySettings 的 UserDefaults，
# 并把系统语言和地区设成简体中文 / zh_CN。不改应用代码。
apply_mainland_holiday_region() {
  local udid="$1"
  xcrun simctl spawn "${udid}" defaults write -g AppleLanguages -array "zh-Hans" || true
  xcrun simctl spawn "${udid}" defaults write -g AppleLocale -string "zh_CN" || true
  xcrun simctl spawn "${udid}" defaults write app.suishi.calendar suishi.holidayRegionPreference -string mainland || true
  local data plist
  data="$(xcrun simctl get_app_container "${udid}" app.suishi.calendar data)"
  mkdir -p "${data}/Library/Preferences"
  plist="${data}/Library/Preferences/app.suishi.calendar.plist"
  python3 - "${plist}" <<'PY'
import os
import plistlib
import sys

path = sys.argv[1]
payload = {}
if os.path.exists(path):
    with open(path, "rb") as handle:
        payload = plistlib.load(handle)
payload["suishi.holidayRegionPreference"] = "mainland"
with open(path, "wb") as handle:
    plistlib.dump(payload, handle)
PY
  LAUNCH_LOCALE_ARGS=(-AppleLocale zh_CN -AppleLanguages "(zh-Hans)")
  echo "Mainland holiday region ready on ${udid}"
}

assert_shot_size() {
  local file="$1"
  local width="$2"
  local height="$3"
  local got_w got_h
  got_w="$(sips -g pixelWidth "${file}" | awk '/pixelWidth/{print $2}')"
  got_h="$(sips -g pixelHeight "${file}" | awk '/pixelHeight/{print $2}')"
  if [ "${got_w}" != "${width}" ] || [ "${got_h}" != "${height}" ]; then
    echo "${file} is ${got_w}x${got_h}, expected ${width}x${height}" >&2
    exit 1
  fi
  echo "Size ${file} ${got_w}x${got_h}"
}

write_shot() {
  local udid="$1"
  local output="$2"
  xcrun simctl io "${udid}" screenshot "${output}"
  bytes="$(stat -f%z "${output}")"
  if [ "${bytes}" -lt 20000 ]; then
    sleep 6
    xcrun simctl io "${udid}" screenshot "${output}"
  fi
  echo "Wrote ${output}"
}

launch_and_shot() {
  local udid="$1"
  local screen="$2"
  local output="$3"
  local pause="$4"
  local date="$5"
  local menu="${6:-}"
  local jump="${7:-}"
  local open_intro="${8:-}"
  local open_quote="${9:-}"
  local scroll_about="${10:-}"
  local -a args=(-screenshot "${screen}" -fixed-date "${date}")
  if [ -n "${menu}" ]; then
    args+=(-month-menu "${menu}")
  fi
  if [ -n "${jump}" ]; then
    args+=(-month-jump "${jump}")
  fi
  if [ -n "${open_intro}" ]; then
    args+=(-open-intro)
  fi
  if [ -n "${open_quote}" ]; then
    args+=(-open-quote)
  fi
  if [ -n "${scroll_about}" ]; then
    args+=(-scroll-about-end)
  fi
  if [ "${#LAUNCH_LOCALE_ARGS[@]}" -gt 0 ]; then
    args+=("${LAUNCH_LOCALE_ARGS[@]}")
  fi
  xcrun simctl terminate "${udid}" app.suishi.calendar >/dev/null 2>&1 || true
  if ! xcrun simctl launch "${udid}" app.suishi.calendar "${args[@]}"; then
    echo "Failed to launch ${screen}" >&2
    xcrun simctl spawn "${udid}" log show --last 2m --style compact | tail -n 100 || true
    exit 1
  fi
  sleep "${pause}"
  write_shot "${udid}" "${output}"
}

# 不带 -screenshot，走真正的标签栏，插画要停在菜单上方。
launch_tabs() {
  local udid="$1"
  local output="$2"
  local pause="$3"
  local date="$4"
  local -a args=(-fixed-date "${date}")
  if [ "${#LAUNCH_LOCALE_ARGS[@]}" -gt 0 ]; then
    args+=("${LAUNCH_LOCALE_ARGS[@]}")
  fi
  xcrun simctl terminate "${udid}" app.suishi.calendar >/dev/null 2>&1 || true
  if ! xcrun simctl launch "${udid}" app.suishi.calendar "${args[@]}"; then
    echo "Failed to launch tabs ${date}" >&2
    xcrun simctl spawn "${udid}" log show --last 2m --style compact | tail -n 100 || true
    exit 1
  fi
  sleep "${pause}"
  write_shot "${udid}" "${output}"
}

capture_tab_set() {
  local udid="$1"
  local prefix="$2"
  local first="$3"
  launch_tabs "${udid}" "${ROOT}/screenshots/${prefix}-beifangxiaonian.png" "${first}" 2027-01-30
  launch_tabs "${udid}" "${ROOT}/screenshots/${prefix}-yushui.png" 6 2027-02-19
  launch_tabs "${udid}" "${ROOT}/screenshots/${prefix}-yuanxiao.png" 6 2027-02-20
  launch_tabs "${udid}" "${ROOT}/screenshots/${prefix}-dongzhi.png" 6 2026-12-22
  launch_tabs "${udid}" "${ROOT}/screenshots/${prefix}-between.png" 6 2026-12-25
}

prepare_simulator "${PHONE}"
launch_and_shot "${PHONE}" home "${ROOT}/screenshots/home.png" 15 2026-06-21
launch_and_shot "${PHONE}" term "${ROOT}/screenshots/term.png" 8 2026-06-21
launch_and_shot "${PHONE}" festival "${ROOT}/screenshots/festival.png" 8 2026-02-17
launch_tabs "${PHONE}" "${ROOT}/screenshots/chuxi.png" 8 2026-02-16
launch_and_shot "${PHONE}" widgets "${ROOT}/screenshots/widgets-chuxi.png" 5 2026-02-16
launch_and_shot "${PHONE}" month "${ROOT}/screenshots/month.png" 5 2026-06-21
launch_and_shot "${PHONE}" month "${ROOT}/screenshots/month-year-menu.png" 6 2026-06-21 year
launch_and_shot "${PHONE}" month "${ROOT}/screenshots/month-month-menu.png" 6 2026-06-21 month
launch_and_shot "${PHONE}" month "${ROOT}/screenshots/month-2035-08.png" 5 2026-06-21 "" 2035-08
launch_and_shot "${PHONE}" about "${ROOT}/screenshots/about.png" 5 2026-06-21
launch_and_shot "${PHONE}" about "${ROOT}/screenshots/about-bottom.png" 5 2026-06-21 "" "" "" "" scroll
launch_and_shot "${PHONE}" widgets "${ROOT}/screenshots/widgets.png" 5 2026-06-21
launch_and_shot "${PHONE}" dongzhi "${ROOT}/screenshots/dongzhi.png" 8 2026-12-22
launch_and_shot "${PHONE}" between "${ROOT}/screenshots/between.png" 6 2026-12-25
launch_tabs "${PHONE}" "${ROOT}/screenshots/intro-lichun.png" 6 2026-02-04
launch_tabs "${PHONE}" "${ROOT}/screenshots/intro-qingming.png" 6 2026-04-05
launch_tabs "${PHONE}" "${ROOT}/screenshots/intro-daxue.png" 6 2026-12-07
launch_tabs "${PHONE}" "${ROOT}/screenshots/intro-zhongqiu.png" 6 2026-09-25
launch_tabs "${PHONE}" "${ROOT}/screenshots/intro-yuanxiao.png" 6 2026-03-03
launch_tabs "${PHONE}" "${ROOT}/screenshots/intro-beifangxiaonian.png" 6 2027-01-30
launch_and_shot "${PHONE}" home "${ROOT}/screenshots/intro-qingming-detail.png" 6 2026-04-05 "" "" open
launch_and_shot "${PHONE}" home "${ROOT}/screenshots/intro-zhongqiu-detail.png" 6 2026-09-25 "" "" open
launch_tabs "${PHONE}" "${ROOT}/screenshots/interval-shuo.png" 6 2026-03-19
launch_tabs "${PHONE}" "${ROOT}/screenshots/interval-shangxian.png" 6 2026-03-26
launch_tabs "${PHONE}" "${ROOT}/screenshots/interval-wang.png" 6 2026-04-02
launch_tabs "${PHONE}" "${ROOT}/screenshots/interval-xiaxian.png" 6 2026-04-10
launch_and_shot "${PHONE}" home "${ROOT}/screenshots/interval-quote.png" 6 2026-03-19 "" "" "" quote
capture_tab_set "${PHONE}" phone 8
xcrun simctl ui "${PHONE}" appearance dark
launch_tabs "${PHONE}" "${ROOT}/screenshots/dark-beifangxiaonian.png" 6 2027-01-30
launch_tabs "${PHONE}" "${ROOT}/screenshots/dark-daxue.png" 6 2026-12-07
launch_tabs "${PHONE}" "${ROOT}/screenshots/dark-between.png" 6 2026-12-05
launch_and_shot "${PHONE}" month "${ROOT}/screenshots/dark-month.png" 5 2026-12-07
launch_and_shot "${PHONE}" widgets "${ROOT}/screenshots/dark-widgets.png" 5 2026-12-07
xcrun simctl ui "${PHONE}" appearance light
xcrun simctl shutdown "${PHONE}" || true

prepare_simulator "${SE}"
launch_tabs "${SE}" "${ROOT}/screenshots/se-chuxi.png" 12 2026-02-16
capture_tab_set "${SE}" se 12
xcrun simctl shutdown "${SE}" || true

prepare_simulator "${MAX}"
capture_tab_set "${MAX}" max 12
xcrun simctl shutdown "${MAX}" || true

prepare_simulator "${IPAD}"
launch_tabs "${IPAD}" "${ROOT}/screenshots/ipad-home.png" 12 2026-06-21
launch_and_shot "${IPAD}" month "${ROOT}/screenshots/ipad-month.png" 8 2026-06-21
launch_and_shot "${IPAD}" about "${ROOT}/screenshots/ipad-about.png" 8 2026-06-21
launch_tabs "${IPAD}" "${ROOT}/screenshots/ipad-between.png" 8 2026-12-25
xcrun simctl shutdown "${IPAD}" || true

# 中国大陆商店图。现有截图已经拍完，再改地区，避免把 month.png 等旧图换成大陆假日。
prepare_simulator "${IPAD13}"
apply_mainland_holiday_region "${IPAD13}"
launch_and_shot "${IPAD13}" month "${ROOT}/screenshots/ipad-month-cn.png" 8 2027-02-06
launch_and_shot "${IPAD13}" month "${ROOT}/screenshots/ipad-month-cn-oct.png" 8 2027-10-01
launch_tabs "${IPAD13}" "${ROOT}/screenshots/ipad-lichun.png" 12 2026-02-04
launch_tabs "${IPAD13}" "${ROOT}/screenshots/ipad-chuxi.png" 8 2026-02-16
launch_tabs "${IPAD13}" "${ROOT}/screenshots/ipad-between.png" 8 2026-12-25
xcrun simctl shutdown "${IPAD13}" || true

prepare_simulator "${PHONE69}"
apply_mainland_holiday_region "${PHONE69}"
launch_and_shot "${PHONE69}" month "${ROOT}/screenshots/month-cn.png" 8 2027-02-06
launch_tabs "${PHONE69}" "${ROOT}/screenshots/phone69-home.png" 12 2026-06-21
launch_tabs "${PHONE69}" "${ROOT}/screenshots/phone69-between.png" 8 2026-12-25
launch_tabs "${PHONE69}" "${ROOT}/screenshots/phone69-lichun.png" 12 2026-02-04
launch_tabs "${PHONE69}" "${ROOT}/screenshots/phone69-chuxi.png" 8 2026-02-16
xcrun simctl shutdown "${PHONE69}" || true

assert_shot_size "${ROOT}/screenshots/ipad-month-cn.png" 2064 2752
assert_shot_size "${ROOT}/screenshots/ipad-month-cn-oct.png" 2064 2752
assert_shot_size "${ROOT}/screenshots/month-cn.png" 1320 2868
assert_shot_size "${ROOT}/screenshots/phone69-home.png" 1320 2868
assert_shot_size "${ROOT}/screenshots/phone69-between.png" 1320 2868
assert_shot_size "${ROOT}/screenshots/phone69-lichun.png" 1320 2868
assert_shot_size "${ROOT}/screenshots/phone69-chuxi.png" 1320 2868
assert_shot_size "${ROOT}/screenshots/ipad-lichun.png" 2064 2752
assert_shot_size "${ROOT}/screenshots/ipad-chuxi.png" 2064 2752
assert_shot_size "${ROOT}/screenshots/ipad-between.png" 2064 2752

required=(
  home term festival month about about-bottom widgets dongzhi between
  chuxi widgets-chuxi se-chuxi
  month-year-menu month-month-menu month-2035-08
  intro-lichun intro-qingming intro-daxue intro-zhongqiu intro-yuanxiao intro-beifangxiaonian
  intro-qingming-detail intro-zhongqiu-detail
  interval-shuo interval-shangxian interval-wang interval-xiaxian interval-quote
  dark-beifangxiaonian dark-daxue dark-between dark-month dark-widgets
  ipad-home ipad-month ipad-about ipad-between
  ipad-month-cn ipad-month-cn-oct month-cn phone69-home phone69-between
  phone69-lichun phone69-chuxi ipad-lichun ipad-chuxi
)
for prefix in phone se max; do
  for page in beifangxiaonian yushui yuanxiao dongzhi between; do
    required+=("${prefix}-${page}")
  done
done
for name in "${required[@]}"; do
  if [ ! -s "${ROOT}/screenshots/${name}.png" ]; then
    echo "Missing screenshots/${name}.png" >&2
    exit 1
  fi
done
