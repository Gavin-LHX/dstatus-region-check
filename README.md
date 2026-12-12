# DStatus Region Check

按 DStatus 的测试分组运行 IPv4 和 IPv6 检测。未指定分组时检测全球平台和 AI。依赖 Linux、Bash、curl、jq、awk、sed、grep 和 sha256sum。

```bash
bash check.sh globe hk ai
ATLAS_SMALL=1 bash check.sh globe jp kr
```

可用分组包括 globe、hk、jp、kr、tw、sea、na、eu、ai。低配置模式限制分组内并行任务。仅输出实际检测到的协议族，使用 RRCv1 与 END 标记。请勿直接公开原始终端日志。

脚本下载并校验 [TragicLife/RegionRestrictionCheck 固定版本](https://github.com/TragicLife/RegionRestrictionCheck/tree/f0a9fe25835f368dda3d5b5cbf42376b7af041e7)，复用分组和单项检测，增加 DStatus 分组映射、双栈输出和部分缺项探测。HTTP 行仅说明网站访问结果，不能确认播放、注册或 AI 服务可用。仅在获授权的节点运行。

本适配器采用 AGPL-3.0，原项目版权及许可见上游仓库。
