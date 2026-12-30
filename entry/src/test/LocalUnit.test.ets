import { describe, expect, it } from '@ohos/hypium';
import { inQuietHours, planConflict, streak, validPhone } from '../main/ets/common/Rules';
import { dayKey, daysAgo, minuteText } from '../main/ets/common/TimeUtil';
import { Plan } from '../main/ets/model/Models';
import { buildPayload, checkCredentials, MAX_PAYLOAD_BYTES, parseResult, utf8 } from '../main/ets/service/ProvisionProtocol';

function plan(id: string, minute: number, enabled: boolean): Plan {
  return { id: id, title: id, note: '', minute: minute, enabled: enabled };
}

function reply(text: string): boolean | undefined {
  const bytes = utf8(text);
  return parseResult(bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.length));
}

export default function localUnitTest() {
  describe('rules', () => {
    it('quietHoursAcrossMidnight', 0, () => {
      expect(inQuietHours(1260, 1260, 420)).assertTrue();
      expect(inQuietHours(0, 1260, 420)).assertTrue();
      expect(inQuietHours(420, 1260, 420)).assertFalse();
      expect(inQuietHours(720, 1260, 420)).assertFalse();
      expect(inQuietHours(720, 700, 730)).assertTrue();
      expect(inQuietHours(720, 720, 720)).assertFalse();
    });

    it('planConflict', 0, () => {
      const a = plan('a', 600, true);
      expect(planConflict(a, [a], true, 1260, 420)).assertEqual('');
      expect(planConflict(a, [a, plan('b', 610, true)], true, 1260, 420).length > 0).assertTrue();
      expect(planConflict(a, [a, plan('b', 615, true)], true, 1260, 420)).assertEqual('');
      expect(planConflict(a, [a, plan('b', 610, false)], true, 1260, 420)).assertEqual('');
      const late = plan('late', 1435, true);
      expect(planConflict(late, [late, plan('early', 5, true)], false, 0, 0).length > 0).assertTrue();
      expect(planConflict(late, [late], true, 1260, 420)).assertEqual('在安静时段内');
      expect(planConflict(late, [late], false, 1260, 420)).assertEqual('');
    });

    it('streak', 0, () => {
      const now = new Date(2026, 0, 2, 9).getTime();
      const day = (n: number): string => dayKey(daysAgo(now, n));
      expect(streak([], now)).assertEqual(0);
      expect(streak([day(0), day(1), day(2)], now)).assertEqual(3);
      expect(streak([day(1), day(2)], now)).assertEqual(2);
      expect(streak([day(0), day(2)], now)).assertEqual(1);
      expect(day(2)).assertEqual('2025-12-31');
    });

    it('format', 0, () => {
      expect(minuteText(450)).assertEqual('07:30');
      expect(validPhone('13800000000')).assertTrue();
      expect(validPhone('+8613800000000')).assertTrue();
      expect(validPhone('abc')).assertFalse();
    });
  });

  describe('provisionProtocol', () => {
    it('payload', 0, () => {
      expect(buildPayload('家', 'a"b').length)
        .assertEqual(utf8('{"type":"provision","ssid":"家","password":"a\\"b"}').length);
      expect(buildPayload('s'.repeat(32), 'p'.repeat(63)).length <= MAX_PAYLOAD_BYTES).assertTrue();
    });

    it('credentials', 0, () => {
      expect(checkCredentials('home', '12345678')).assertEqual('');
      expect(checkCredentials('home', '')).assertEqual('');
      expect(checkCredentials('', '12345678').length > 0).assertTrue();
      expect(checkCredentials('home', '1234567').length > 0).assertTrue();
      expect(checkCredentials('家'.repeat(11), '12345678').length > 0).assertTrue();
      expect(checkCredentials('\u0001'.repeat(32), '\u0001'.repeat(63)).length > 0).assertTrue();
    });

    it('result', 0, () => {
      expect(reply('{"type":"provision_result","code":0}')).assertTrue();
      expect(reply('{"type":"provision_result","code":1}\0')).assertFalse();
      expect(reply('{"type":"other","code":0}') === undefined).assertTrue();
      expect(reply('not json') === undefined).assertTrue();
    });
  });
}
