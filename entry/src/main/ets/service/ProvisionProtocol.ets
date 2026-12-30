import { util } from '@kit.ArkTS';

// 协议来源：HI_AI 固件 docs/ble-provisioning_zh.md、
// bsp/ble/src/ble_uart_server.c、middleware/ble_provision/src/json_protocol.c。

export const DEVICE_NAME_PREFIX: string = 'HI-AI-';
export const SERVICE_UUID: string = '0000ABCD-0000-1000-8000-00805F9B34FB';
/** 手机写入 */
export const RX_UUID: string = '0000EFEF-0000-1000-8000-00805F9B34FB';
/** 玩偶通知 */
export const TX_UUID: string = '0000CDEF-0000-1000-8000-00805F9B34FB';
/** 固件要求整条消息小于 256 字节，且一次写完 */
export const MAX_PAYLOAD_BYTES: number = 255;

interface ProvisionRequest {
  readonly type: string;
  readonly ssid: string;
  readonly password: string;
}

interface ProvisionReply {
  readonly type?: string;
  readonly code?: number;
}

export function utf8(text: string): Uint8Array {
  return new util.TextEncoder().encodeInto(text);
}

export function buildPayload(ssid: string, password: string): Uint8Array {
  const request: ProvisionRequest = { type: 'provision', ssid: ssid, password: password };
  return utf8(JSON.stringify(request));
}

/** 检查 Wi-Fi 信息，返回错误说明；通过时返回空字符串 */
export function checkCredentials(ssid: string, password: string): string {
  const ssidBytes = utf8(ssid).length;
  if (ssidBytes === 0) {
    return '请输入 Wi-Fi 名称';
  }
  if (ssidBytes > 32) {
    return 'Wi-Fi 名称过长';
  }
  const passwordBytes = utf8(password).length;
  if (passwordBytes > 0 && (passwordBytes < 8 || passwordBytes > 63)) {
    return 'Wi-Fi 密码应为 8 到 63 位；没有密码的网络请留空';
  }
  if (buildPayload(ssid, password).length > MAX_PAYLOAD_BYTES) {
    return 'Wi-Fi 名称和密码中的特殊字符过多，超出玩偶能接收的长度';
  }
  return '';
}

/** 解析玩偶回传。返回 undefined 表示这不是配网结果，应忽略 */
export function parseResult(data: ArrayBuffer): boolean | undefined {
  try {
    const text = util.TextDecoder.create('utf-8').decodeToString(new Uint8Array(data));
    // 固件按 C 字符串发送，末尾可能带 \0
    const reply = JSON.parse(text.replace(/\0+$/, '')) as ProvisionReply;
    if (reply.type !== 'provision_result' || reply.code === undefined) {
      return undefined;
    }
    return reply.code === 0;
  } catch (err) {
    return undefined;
  }
}
