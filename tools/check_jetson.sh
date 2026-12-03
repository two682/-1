#!/usr/bin/env bash
# Jetson 环境自检：一条命令看清还缺什么
#   bash tools/check_jetson.sh
set -u
ok()   { printf "  [OK]   %s\n" "$1"; }
miss() { printf "  [MISS] %s\n" "$1"; }
info() { printf "  [--]   %s\n" "$1"; }

echo "==== 1. 平台 ===="
echo "  架构: $(uname -m)   内核: $(uname -r)"
echo "  CPU : $(nproc) 核   内存: $(free -h | awk '/Mem:/{print $2}')   磁盘可用: $(df -h . | awk 'NR==2{print $4}')"
[ "$(uname -m)" = "aarch64" ] && ok "aarch64（Jetson）" || info "不是 aarch64，这里可能不是 Jetson"

echo
echo "==== 2. 编译工具 ===="
for c in gcc g++ cmake make; do
  if command -v $c >/dev/null 2>&1; then ok "$c $(command -v $c)"; else miss "$c"; fi
done

echo
echo "==== 3. 依赖库 ===="
if pkg-config --exists opencv4 2>/dev/null; then ok "OpenCV $(pkg-config --modversion opencv4)"; 
elif [ -d /usr/include/opencv4 ]; then ok "OpenCV（头文件在 /usr/include/opencv4）";
else miss "OpenCV（libopencv-dev）"; fi

[ -d /usr/include/eigen3/Eigen ] && ok "Eigen3" || miss "Eigen3（libeigen3-dev）"
pkg-config --exists fmt    2>/dev/null && ok "fmt $(pkg-config --modversion fmt)"         || miss "fmt（libfmt-dev）"
pkg-config --exists spdlog 2>/dev/null && ok "spdlog $(pkg-config --modversion spdlog)"   || miss "spdlog（libspdlog-dev）"
pkg-config --exists yaml-cpp 2>/dev/null && ok "yaml-cpp $(pkg-config --modversion yaml-cpp)" || miss "yaml-cpp（libyaml-cpp-dev）"
[ -f /usr/include/libusb-1.0/libusb.h ] && ok "libusb-1.0" || miss "libusb-1.0（libusb-1.0-0-dev）"

echo
echo "==== 4. OpenVINO ===="
if [ -f "$HOME/openvino/openvino/libs/libopenvino.so" ]; then
  ok "C++ 运行时: $HOME/openvino/openvino"
elif [ -f /opt/intel/openvino/runtime/libs/libopenvino.so ]; then
  ok "C++ 运行时: /opt/intel/openvino/runtime"
elif [ -d ../openvino ]; then
  ok "C++ 运行时: ../openvino"
else
  miss "OpenVINO C++ 运行时（pip3 install --target ~/openvino openvino）"
fi
python3 -c "import openvino,sys; print('  [OK]   openvino', openvino.__version__)" 2>/dev/null || miss "openvino python 包"

echo
echo "==== 5. 海康 MVS SDK ===="
for d in /opt/MVS/lib/aarch64 /opt/MVS/lib/64; do
  if [ -d "$d" ]; then
    ok "MVS 库目录 $d"
    ls "$d" | grep -E "libMvCameraControl|libMvUsb3vTL|libMvCamLVision" | sed 's/^/         /'
    break
  fi
done
[ -d /opt/MVS ] || miss "MVS 未安装（下载 aarch64 版）"

echo
echo "==== 6. 相机 ===="
if command -v lsusb >/dev/null 2>&1 && lsusb | grep -q "2bdf"; then
  ok "$(lsusb | grep 2bdf | head -1 | cut -c1-60)"
  for dev in /sys/bus/usb/devices/*/; do
    if [ "$(cat "$dev/idVendor" 2>/dev/null)" = "2bdf" ]; then
      spd=$(cat "$dev/speed" 2>/dev/null)
      case "$spd" in
        5000|10000) ok "USB 速率 ${spd} Mbps" ;;
        480) info "USB 速率 480 Mbps（USB2，带宽不够 120fps）" ;;
        *) info "USB 速率 ${spd} Mbps" ;;
      esac
    fi
  done
else
  miss "总线上没有 2bdf（相机没插好或没识别）"
fi

echo
echo "==== 7. CAN ===="
if ip link show can0 >/dev/null 2>&1; then
  ok "can0: $(ip -br link show can0 | awk '{print $2, $3}')"
else
  info "没有 can0（云台阶段才需要）"
fi

echo
echo "==== 8. 项目文件 ===="
for f in CMakeLists.txt configs/hik.yaml tasks/auto_aim/solver.cpp src/standard.cpp; do
  [ -f "$f" ] && ok "$f" || miss "$f"
done
[ -d io/lib ] && ok "io/lib（记得换成 aarch64 的 SDK 库）" || miss "io/lib"
[ -f build/standard ] && ok "已编译 build/standard" || info "还没编译（cmake -B build && cmake --build build -j6）"

echo
echo "==== 检查结束 ===="
echo "把 [MISS] 的行发我，我告诉你缺什么、怎么装。"
