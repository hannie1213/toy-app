import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { access, ble, constant } from '@kit.ConnectivityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  buildPayload,
  DEVICE_NAME_PREFIX,
  parseResult,
  RX_UUID,
  SERVICE_UUID,
  TX_UUID
} from './ProvisionProtocol';

const TAG: string = 'BleProvisioner';
const PERMISSION: Permissions = 'ohos.permission.ACCESS_BLUETOOTH';
const CONNECT_TIMEOUT: number = 15000;
const MTU_TIMEOUT: number = 5000;
/**
 * 固件不回传进度，JSON 有误时也不回传，所以必须自己计时。
 * 固件最多扫描 8 次、连接 8 次，再等 30 秒获取地址，失败时可能要几分钟才有结果。
 */
const RESULT_TIMEOUT: number = 300000;
const TARGET_MTU: number = 512;
/** ATT 协议头占 3 字节 */
const ATT_HEADER: number = 3;

export interface FoundDevice {
  readonly deviceId: string;
  readonly name: string;
  readonly rssi: number;
}

/** 可以等待、只会落定一次、带超时的结果 */
class Waiter<T> {
  readonly promise: Promise<T>;
  private resolveFn: (value: T) => void = () => {};
  private rejectFn: (err: Error) => void = () => {};
  private timer: number = -1;

  constructor() {
    this.promise = new Promise<T>((resolve: (value: T) => void, reject: (err: Error) => void) => {
      this.resolveFn = resolve;
      this.rejectFn = reject;
    });
    // 流程提前结束时可能没有人等待它，避免未处理的拒绝
    this.promise.catch(() => {});
  }

  resolve(value: T): void {
    clearTimeout(this.timer);
    this.resolveFn(value);
  }

  reject(message: string): void {
    clearTimeout(this.timer);
    this.rejectFn(new Error(message));
  }

  wait(timeout: number, message: string): Promise<T> {
    this.timer = setTimeout(() => this.reject(message), timeout);
    return this.promise;
  }
}

export class BleProvisioner {
  private scanning: boolean = false;
  private client: ble.GattClientDevice | undefined = undefined;
  private cancelled: boolean = false;

  /** 申请蓝牙权限；以前拒绝过、系统不再弹窗时，改为打开权限设置弹窗 */
  async requestPermission(context: common.UIAbilityContext): Promise<boolean> {
    const manager = abilityAccessCtrl.createAtManager();
    const first = await manager.requestPermissionsFromUser(context, [PERMISSION]);
    if (first.authResults[0] === 0) {
      return true;
    }
    if (first.dialogShownResults?.[0]) {
      return false;
    }
    const second = await manager.requestPermissionOnSetting(context, [PERMISSION]);
    return second[0] === 0;
  }

  bluetoothOn(): boolean {
    return access.getState() === access.BluetoothState.STATE_ON;
  }

  startScan(onFound: (devices: FoundDevice[]) => void): void {
    this.stopScan();
    ble.on('BLEDeviceFind', (results: Array<ble.ScanResult>) => {
      const devices = results
        .filter((r: ble.ScanResult) => r.deviceName.startsWith(DEVICE_NAME_PREFIX))
        .map((r: ble.ScanResult): FoundDevice => {
          return { deviceId: r.deviceId, name: r.deviceName, rssi: r.rssi };
        });
      if (devices.length > 0) {
        onFound(devices);
      }
    });
    try {
      // 接口约定传 null 表示不过滤；按名称前缀的筛选在上面的回调里做
      ble.startBLEScan(null!, { interval: 0, dutyMode: ble.ScanDuty.SCAN_MODE_LOW_LATENCY });
      this.scanning = true;
    } catch (err) {
      ble.off('BLEDeviceFind');
      throw new Error(`无法开始搜索（错误码 ${(err as BusinessError).code}）`);
    }
  }

  stopScan(): void {
    if (!this.scanning) {
      return;
    }
    this.scanning = false;
    try {
      ble.off('BLEDeviceFind');
      ble.stopBLEScan();
    } catch (err) {
      hilog.warn(0, TAG, 'stop scan failed: %{public}d', (err as BusinessError).code);
    }
  }

  /**
   * 把 Wi-Fi 信息发给玩偶并等待结果。成功时正常返回，失败时抛出带说明的 Error。
   * 密码不写日志，也不保存。
   */
  async provision(deviceId: string, ssid: string, password: string, onStage: (text: string) => void): Promise<void> {
    this.stopScan();
    this.close();
    this.cancelled = false;
    const payload = buildPayload(ssid, password);
    const connected = new Waiter<void>();
    const mtuReady = new Waiter<number>();
    const result = new Waiter<boolean>();

    try {
      const client = ble.createGattClientDevice(deviceId);
      this.client = client;
      client.on('BLEConnectionStateChange', (state: ble.BLEConnectionChangeState) => {
        if (state.state === constant.ProfileConnectionState.STATE_CONNECTED) {
          connected.resolve();
        } else if (state.state === constant.ProfileConnectionState.STATE_DISCONNECTED) {
          // 固件回传结果后会主动断开；若结果已收到，下面的 reject 不起作用
          connected.reject('连接玩偶失败，请靠近一些再试');
          mtuReady.reject('与玩偶的连接断开了，请重试');
          result.reject('玩偶断开了连接，但没有收到配网结果。如果玩偶又亮起黄灯，说明没有成功，请重试');
        }
      });
      client.on('BLEMtuChange', (mtu: number) => mtuReady.resolve(mtu));
      // 固件会把同一结果发两次，Waiter 只取第一次
      client.on('BLECharacteristicChange', (c: ble.BLECharacteristic) => {
        const ok = parseResult(c.characteristicValue);
        if (ok !== undefined) {
          result.resolve(ok);
        }
      });

      onStage('正在连接玩偶…');
      client.connect();
      await connected.wait(CONNECT_TIMEOUT, '连接玩偶超时，请靠近一些再试');
      this.checkCancelled();

      const services = await client.getServices();
      const service = services.find((s: ble.GattService) => s.serviceUuid.toUpperCase() === SERVICE_UUID);
      const rx = service?.characteristics.find(
        (c: ble.BLECharacteristic) => c.characteristicUuid.toUpperCase() === RX_UUID);
      const tx = service?.characteristics.find(
        (c: ble.BLECharacteristic) => c.characteristicUuid.toUpperCase() === TX_UUID);
      if (!rx || !tx) {
        throw new Error('这台设备没有配网服务，请确认选对了玩偶');
      }

      client.setBLEMtuSize(TARGET_MTU);
      const mtu = await mtuReady.wait(MTU_TIMEOUT, '与玩偶协商传输长度超时，请重试');
      if (payload.length > mtu - ATT_HEADER) {
        throw new Error('蓝牙单次传输长度不够，无法发送这组 Wi-Fi 信息');
      }
      await client.setCharacteristicChangeNotification(tx, true);
      this.checkCancelled();

      onStage('正在发送 Wi-Fi 信息…');
      rx.characteristicValue = payload.buffer.slice(payload.byteOffset, payload.byteOffset + payload.length);
      await client.writeCharacteristicValue(rx, ble.GattWriteType.WRITE_NO_RESPONSE);

      onStage('玩偶正在连接 Wi-Fi，最多几分钟…');
      const ok = await result.wait(RESULT_TIMEOUT, '玩偶一直没有回应，请等它亮黄灯后重试');
      if (!ok) {
        throw new Error('玩偶没有连上 Wi-Fi。请核对名称和密码，并确认是 2.4GHz 网络；等玩偶重新亮黄灯后再试');
      }
    } catch (err) {
      const e = err as BusinessError;
      hilog.error(0, TAG, 'provision failed: %{public}s', `${e.code ?? ''}`);
      // 系统错误带错误码，自己抛出的错误只带说明
      throw new Error(e.code ? `蓝牙出错（错误码 ${e.code}），请重试` : e.message);
    } finally {
      this.close();
    }
  }

  /** 离开页面时调用 */
  cancel(): void {
    this.cancelled = true;
    this.stopScan();
    this.close();
  }

  private checkCancelled(): void {
    if (this.cancelled) {
      throw new Error('已取消');
    }
  }

  private close(): void {
    const client = this.client;
    this.client = undefined;
    if (!client) {
      return;
    }
    try {
      client.off('BLEConnectionStateChange');
      client.off('BLEMtuChange');
      client.off('BLECharacteristicChange');
      client.close();
    } catch (err) {
      hilog.warn(0, TAG, 'close failed: %{public}d', (err as BusinessError).code);
    }
  }
}
