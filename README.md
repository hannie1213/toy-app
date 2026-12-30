# 福气小羊 · 家长端 App

智能玩偶“福气小羊·暖暖”（WS63 / HI_AI 固件）的鸿蒙配套 App，ArkTS 编写，支持手机和电脑（2in1）。

## 功能

| 页面 | 内容 | 是否作用于真实玩偶 |
| --- | --- | --- |
| 连接 Wi-Fi | 蓝牙搜索 `HI-AI-xxxxxx`，发送 Wi-Fi 信息，引导绑定小智控制台 | 是（待真机验证） |
| 首页 | 今日互动、好习惯、连续打卡、今日动态 | 否，本机数据 |
| 陪伴 | 音量、灯光、动作、立即停止 | 否，演示模式 |
| 乐园 | 陪伴计划增删改、时间冲突提示 | 否，只存手机 |
| 成长 | 习惯打卡、近 7 天互动次数 | 否，本机数据 |
| 我的 | 守护规则、SOS 联系人、三套主题 | 否，只存手机 |

当前固件只在配网时开启蓝牙，不接受蓝牙遥控。以后有了控制接口，实现 `entry/src/main/ets/service/ToyLink.ets` 里的 `ToyLink`，并在 `AppStore.link()` 返回它即可。

## 运行

1. 用 DevEco Studio 打开本目录，等待同步完成。
2. 在 File > Project Structure > Signing Configs 勾选自动签名。
3. 选择手机或模拟器运行。蓝牙配网需要真机。

## 配网协议

取自 HI_AI 固件源码，实现见 `ProvisionProtocol.ets` 和 `BleProvisioner.ets`。

- 服务 `0xABCD`；写入特征 `0xEFEF`（无响应写）；通知特征 `0xCDEF`
- 写入 `{"type":"provision","ssid":"...","password":"..."}`，小于 256 字节，一次写完，所以先协商 MTU
- 返回 `{"type":"provision_result","code":0}`，0 为成功，1 为失败。固件随后关闭蓝牙；失败时约 6 秒后重新亮黄灯，可再次配网
- 名称或密码有误时，固件会反复重试，可能要几分钟才返回失败，App 最多等 5 分钟
- 玩偶只支持 2.4GHz Wi-Fi

Wi-Fi 密码不保存，也不写日志。

## 测试

`entry/src/test/LocalUnit.test.ets` 覆盖安静时段、计划冲突、连续打卡和配网协议。
