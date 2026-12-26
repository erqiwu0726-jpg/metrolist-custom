# Metrolist Custom · Android ARM64

[Metrolist](https://github.com/MetrolistGroup/Metrolist) 个人定制版，内置 Mihomo，支持导入订阅、测速和手动选择节点。保留封面分享、音乐榜单和歌词翻译。与官方发行渠道相互独立。

## 手机上更新

在 [Releases](https://github.com/erqiwu0726-jpg/metrolist-custom/releases) 选择正式版的 **Metrolist-Custom-arm64.apk**，直接覆盖安装同签名定制版。首次切换时请勿卸载旧版。官方版包名不同，会独立安装。14.0.0-custom.155 对仓库名称区分大小写，需要手动覆盖安装一次。

之后在「设置 → 更新」检查。启用内置节点后，更新器也通过该节点连接 GitHub。应用只接受本仓库的指定 APK，核验 SHA-256、包名、版本和签名。若系统提示签名冲突，请取消并核对原安装包。

## 维护与构建

每日检查官方最新稳定版。发现新版本后，在一次性环境中将定制改动应用于该版本，编译并测试 Android 端。合并冲突、测试失败、签名不符的构建不会推送到手机。候选包没有正式签名，需复核、签名并发布后才能更新。

本仓库用上游提交和补丁保留可复现的源码，避免复制官方的发布工作流。构建机需要 Git、Python 3.11+、JDK 25.0.5.1+2、Android SDK 37.2、Build Tools 37.0.0、NDK 30.0.16248370、CMake 4.1.2 以及已设置的 ANDROID_HOME。克隆本仓库后，从仓库根目录执行以下命令。

```bash
overlay=$PWD
git clone --no-checkout https://github.com/MetrolistGroup/Metrolist.git ../Metrolist-build
cd ../Metrolist-build
git checkout --detach "$(cat "$overlay/base-commit")"
git submodule update --init --recursive
bash "$overlay/prepare.sh"
bash gradlew :androidApp:assembleStandardDebug -PcustomBuild=159
```

在新版本上遇到冲突时，先适配补丁、更新 base-commit 和 base-version，再复核干净构建。构建号必须大于上一次发布值。发布对应源码包中已包含依赖和应用补丁后的源码，在其 Metrolist 目录直接执行最后一行即可。另行编译的签名不同，不能覆盖原定制包。

## 签名与发布

仅维护者需要这一步。主分支的候选构建通过后，在 Linux 上安装 jq、zstd，登录 GitHub CLI，把本机原签名文件的路径设为 METROLIST_DEBUG_KEYSTORE_PATH，在定制仓库根目录运行 `bash sign-and-stage.sh 构建运行ID`。脚本在本地签名，将签名前后 APK 的差异和校验值写入 publish.json。请在候选文件过期前核对并仅提交此文件到 main 触发发布。签名私钥不能提交或上传。相同版本号只发布一次。

发布流程要求候选构建成功且补丁一致。GitHub 在原候选包上还原签名，检查应用文件内容逐项一致，再核验签名证书、包名、版本、架构、Mihomo 和文件摘要。源码和 APK 上传齐全后才公开版本。

[上游源码](https://github.com/MetrolistGroup/Metrolist) 与本仓库沿用 GNU GPL v3 许可。另见 [libmihomo-android v0.3.13](https://github.com/oviron/libmihomo-android/tree/v0.3.13)、[Mihomo](https://github.com/MetaCubeX/mihomo) 和源码内的第三方许可声明。
