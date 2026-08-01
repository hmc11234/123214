## MoonCompat 项目申报书

基本信息

- 项目名称：MoonCompat：MoonBit 公共 API 兼容性检查工具
- 参赛者：韩明晨
- 联系方式：3411237546@qq.com
- GitHub 仓库链接：https://github.com/hmc11234/123214
- 项目方向：MoonBit 开发工具 / API 兼容性与版本发布
- 是否为移植项目：否

项目简介

MoonCompat 面向 MoonBit 开源库作者，通过解析 `moon info` 生成的 `.mbti` 公共接口，对比两个版本的函数、类型、结构体、枚举、错误类型和 trait，识别可能导致下游项目无法编译的接口变化，并给出 major、minor 或 patch 版本建议。项目适用于开源库发布检查、持续集成、代码评审和依赖升级评估，帮助维护者在发布前发现兼容性风险。

核心功能范围

- 实现 `.mbti` 词法分析、容错语法解析和统一公共 API 模型；
- 支持函数参数、返回值、泛型约束、异步及错误声明的差异检查；
- 支持结构体字段、枚举成员、trait 方法和可见性变化检查；
- 将变化划分为破坏性变更、兼容新增、补丁修改和信息提示；
- 根据 Semantic Versioning 规则生成版本升级建议；
- 输出终端、JSON、Markdown 和 SARIF 报告，支持 CI 失败阈值及忽略策略；
- 提供完整 README、规则说明、可运行示例、单元测试和 GitHub Actions；
- 将解析库和兼容性规则引擎发布至 mooncakes.io。

移植或参考说明

- 项目性质：原创项目，不移植、不复制其他开源项目代码；
- 参考规范：Semantic Versioning 2.0.0 与 MoonBit 工具链公开的 `.mbti` 接口格式；
- 本项目许可证：Apache License 2.0；
- 解析器、差异模型、兼容性规则、报告系统和命令行工具均使用 MoonBit 独立实现。
