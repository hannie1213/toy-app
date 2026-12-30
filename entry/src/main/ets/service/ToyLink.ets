/** App 发给玩偶的控制指令 */
export enum ToyCommand {
  VOLUME = 'volume',
  LIGHT = 'light',
  ACTION = 'action',
  STORY = 'story',
  STOP = 'stop'
}

export interface SendResult {
  readonly ok: boolean;
  readonly message: string;
}

/**
 * 控制通道的统一入口。界面只依赖这个接口，
 * 接入真实通道时新增一个实现，并在 AppStore.link() 里返回它即可。
 */
export interface ToyLink {
  send(command: ToyCommand, value: string): Promise<SendResult>;
}

/** 演示通道：只在 App 内生效，不会发给玩偶 */
export class DemoLink implements ToyLink {
  async send(command: ToyCommand, value: string): Promise<SendResult> {
    return { ok: true, message: '演示模式：指令没有发给玩偶' };
  }
}

export class OfflineLink implements ToyLink {
  async send(command: ToyCommand, value: string): Promise<SendResult> {
    return { ok: false, message: '遥控通道还没有接入玩偶' };
  }
}
