<div align="center">

# OP11-5.15.180-PureOpt

**一加 11（SM8550 / `kalama`）个人自用纯净优化内核构建仓库**

面向日用流畅与游戏稳帧 · 纯净无内置 Root · `-O3` + `ThinLTO` + `Cortex-A715` · **BORE** · **ADIOS** · **LZ4KD** · **BBRv3** · **Re-Kernel**

[![Build OP11 PureOpt](https://img.shields.io/github/actions/workflow/status/flechazo-crushed/OP11-5.15.180-PureOpt/build-op11-pureopt.yml?style=for-the-badge&logo=githubactions&logoColor=white&label=Build)](https://github.com/flechazo-crushed/OP11-5.15.180-PureOpt/actions/workflows/build-op11-pureopt.yml)
![Device](https://img.shields.io/badge/Device-OnePlus%2011%20(SM8550)-EB0028?style=for-the-badge)
![Kernel](https://img.shields.io/badge/Kernel-5.15.180%20OKI-2E8B57?style=for-the-badge)
![Personal Use](https://img.shields.io/badge/Usage-Personal%20Build-6C4AB6?style=for-the-badge)

</div>

> [!NOTE]
> **自用声明**：本仓库仅供个人学习、研究与自用（当前主力环境为一加 11 移植版 ColorOS 17，对应 `5.15.180` OKI 底包），不提供公开技术支持。刷机有风险，操作前请务必备份当前槽位的 `boot.img`，任何后果需自行承担。

---

## 本仓库定制特色

本项目在 [Bouteillepleine/OnePlus-KsuNext_NMS](https://github.com/Bouteillepleine/OnePlus-KsuNext_NMS) 的构建框架基础上，针对一加 11 日用丝滑与游戏稳帧需求做了定向精简与增强：

| 类别 | 定制内容 |
| :--- | :--- |
| **纯净无内置 Root** | 默认关闭 KernelSU Next、SUSFS、NoMount Suite (NMS)、VPNHide 与 NetHunter，保持内核纯净（不干扰用户在 `init_boot` 自行维护的 Root 方案） |
| **编译与微架构优化** | 启用 **`-O3`**、**`ThinLTO`**（可选 `Full LTO`）、上游 `opt` 优化补丁，并借鉴 Dragonw1nd 为 SM8550 注入 **`-mtune=cortex-a715`** 架构调优 |
| **CPU / I/O 调度** | 集成 **BORE** CPU 调度器（开机默认启用）与 **ADIOS** 块设备 I/O 调度器 |
| **LZ4KD 内置 ZRAM** | 提供 `enable_lz4kd` 开关：开启后自动打入 5.15 `lz4kd` 补丁并将 `zram`/`zsmalloc` 编入内核，同时通过内核模块黑名单静默跳过原厂 `zram`、`zsmalloc`、`oplus_bsp_hybridswap_zram`、`oplus_bsp_zsmalloc` 避免冲突 |
| **网络与安全** | 内置 **BBRv3 + ECN**、WireGuard、IP sets / IPv6 NAT / TTL；同步应用上游 5.15 关键 **CVE 安全修复**、**BBG LSM**、**Droidspaces** 与 **NTSync** |
| **墓碑支持** | 同步构建与本内核版本完全匹配的 **Re-Kernel**（`rekernel.ko`）模块，适配 NoActive / Freezeit 等墓碑 |
| **KMI 与刷入适配** | 每次构建强制执行官方 `.180` KMI 符号校验（0 CRC 变更）；AnyKernel3 放开 `do.check_boot_version=0`，方便从其他第三方内核直接覆盖刷入 |

---

## 云编译与参数说明

进入仓库的 **Actions → `Build OP11 5.15.180 PureOpt (C17 Port)` → Run workflow** 即可手动触发编译，支持以下可调参数：

| 参数 | 默认值 | 说明 |
| :--- | :---: | :--- |
| `optimize_level` | `O3` | 编译器优化等级（`O3` / `O2`） |
| `lto_mode` | `thin` | LTO 模式（`thin` 速度快、免费 Runner 稳定通过；`full` 内存占用极高，可能超出免费 Runner 限制） |
| `enable_lz4kd` | `true` | 开启后编译 `lz4kd` + 内置 ZRAM 并屏蔽原厂 `hybridswap_zram` 模块；关闭且未启用 MEMCOMP 时保留原厂 ZRAM 行为 |
| `enable_memcomp` | `false` | 实验性匿名页内存压缩，启用时须将 `enable_lz4kd` 设为 `false`，不加载 ZRAM |
| `memcomp_compressor` | `lz4kd` | MEMCOMP 独立压缩算法，可选 `lz4kd`、`lz4`、`zstd` |
| `rekernel_module` | `true` | 同步编译配套 `ReKernel_*.zip` |
| `enable_bore` | `true` | 启用 BORE CPU 调度器 |
| `enable_adios` | `true` | 启用 ADIOS I/O 调度器 |

### 产物说明
- `AK3_OP11_android13-5.15.180_PureOpt_O3[_LZ4KD].zip`：AnyKernel3 内核刷机包（使用 Kernel Flasher 或第三方 Recovery 刷入）
- `ReKernel_OP11-5.15.180_android13-5.15.zip`：配套 Re-Kernel 模块（需配合 Root 管理器使用）

> [!TIP]
> 若开启 `enable_lz4kd`，由于 ColorOS 开机后期脚本可能会将 I/O 调度改回 `bfq` 或尝试重置 zRAM，建议搭配自定义开机脚本/模块在系统启动完成后确认 `zram0` 为 `lz4kd`、`sd*` 调度为 `adios`、TCP 拥塞控制为 `bbr3` 以及 `vm/page-cluster=0`。

---

## 致谢与原作者（Credits）

本仓库仅做面向个人设备的整合与配置调整，核心代码、构建系统、补丁与工具链均归属于以下优秀的开源项目与原作者：

- **[Bouteillepleine/OnePlus-KsuNext_NMS](https://github.com/Bouteillepleine/OnePlus-KsuNext_NMS)** — 本仓库直接基于其构建工作流、设备配置、CVE / 优化补丁集与预编译工具链缓存进行定制
- **[WildKernels/OnePlus_KernelSU_SUSFS](https://github.com/WildKernels/OnePlus_KernelSU_SUSFS)** — 上游基础仓库
- **[nullptr-t-oss/Dragonw1nd-Kernels](https://github.com/nullptr-t-oss/Dragonw1nd-Kernels)** — 参考 `-mtune=cortex-a715` 等 SM8550 编译优化思路
- **[ExmikoN/SukiSU_patch](https://github.com/ExmikoN/SukiSU_patch)** — 5.15 内核 `lz4kd` 压缩算法补丁来源
- **[firelzrd/bore-scheduler](https://github.com/firelzrd/bore-scheduler)** & **[firelzrd/adios](https://github.com/firelzrd/adios)** — BORE CPU 调度器与 ADIOS I/O 调度器
- **[Sakion-Team/Re-Kernel](https://github.com/Sakion-Team/Re-Kernel)** — Re-Kernel 墓碑唤醒模块
- **[google/bbr](https://github.com/google/bbr)** — BBRv3 拥塞控制算法
- **[vc-teahouse/Baseband-guard](https://github.com/vc-teahouse/Baseband-guard)** — BBG LSM 基带保护
- **[ravindu644/Droidspaces-OSS](https://github.com/ravindu644/Droidspaces-OSS)** — Droidspaces 支持
- **[osm0sis/AnyKernel3](https://github.com/osm0sis/AnyKernel3)** — AnyKernel3 刷机打包框架
