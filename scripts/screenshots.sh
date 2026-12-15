#!/bin/bash
# Build the unsigned simulator app and save screenshots.
# Today, the solar-term detail, the month, about, and the widgets use 2026-06-21 (夏至).
# The festival screen uses 2026-02-17 (春节). chuxi.png is 2026-02-16 (除夕).
# dongzhi.png is 2026-12-22. between.png is 2026-12-25, between 冬至 and 小寒.
# month.png is the month header closed. month-year-menu.png and month-month-menu.png
# open those menus. month-2035-08.png jumps to August 2035 and shows 回到今天.
# dark-*.png are taken with the simulator in Dark Mode. The app stays on rice paper:
# 北方小年 2027-01-30, 大雪 2026-12-07, the interval day 2026-12-05, the month, and the widgets.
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
echo "Simulators phone=${PHONE} se=${SE} max=${MAX}"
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
  xcrun simctl terminate "${udid}" app.suishi.calendar >/dev/null 2>&1 || true
  if ! xcrun simctl launch "${udid}" app.suishi.calendar -fixed-date "${date}"; then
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
xcrun simctl ui "${MAX}" appearance light
# App Store 6.9 英寸要求 1320×2868。日期和入口与已有小图一致，状态栏沿用上面的 9:41。
launch_tabs "${MAX}" "${ROOT}/screenshots/store-1-lichun.png" 12 2026-02-04
launch_tabs "${MAX}" "${ROOT}/screenshots/store-2-chuxi.png" 8 2026-02-16
launch_tabs "${MAX}" "${ROOT}/screenshots/store-3-wang.png" 8 2026-04-02
launch_and_shot "${MAX}" month "${ROOT}/screenshots/store-4-month.png" 6 2026-06-21
launch_and_shot "${MAX}" widgets "${ROOT}/screenshots/store-5-widgets.png" 6 2026-06-21
capture_tab_set "${MAX}" max 8
xcrun simctl shutdown "${MAX}" || true

required=(
  home term festival month about about-bottom widgets dongzhi between
  chuxi widgets-chuxi se-chuxi
  month-year-menu month-month-menu month-2035-08
  intro-lichun intro-qingming intro-daxue intro-zhongqiu intro-yuanxiao intro-beifangxiaonian
  intro-qingming-detail intro-zhongqiu-detail
  interval-shuo interval-shangxian interval-wang interval-xiaxian interval-quote
  dark-beifangxiaonian dark-daxue dark-between dark-month dark-widgets
  store-1-lichun store-2-chuxi store-3-wang store-4-month store-5-widgets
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
for name in store-1-lichun store-2-chuxi store-3-wang store-4-month store-5-widgets; do
  width="$(sips -g pixelWidth "${ROOT}/screenshots/${name}.png" | awk '/pixelWidth/ {print $2}')"
  height="$(sips -g pixelHeight "${ROOT}/screenshots/${name}.png" | awk '/pixelHeight/ {print $2}')"
  echo "${name}.png ${width}x${height}"
  if [ "${width}" != "1320" ] || [ "${height}" != "2868" ]; then
    echo "${name}.png is ${width}x${height}, expected 1320x2868" >&2
    exit 1
  fi
done
