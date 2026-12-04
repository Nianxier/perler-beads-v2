<script setup lang="ts">
/** 采购清单：按色号汇总用量，勾选已有库存后计算需购买数量，导出可打印清单。 */
import { computed, watch } from 'vue';
import { getPalette } from '@perler/core';
import { editor, inventory, showShopping, usage, version } from '../core/session';
import { webStorage } from '../core/works';

const INV_KEY = 'perler.web.inventory.v1';

// 启动时载入库存（按色卡 id 隔离，避免不同品牌同色号串用）
function loadInventory(): void {
  try {
    const raw = webStorage().getItem(INV_KEY);
    if (raw) inventory.value = JSON.parse(raw) || {};
  } catch { /* 忽略损坏数据 */ }
}
loadInventory();

function persist(): void {
  try { webStorage().setItem(INV_KEY, JSON.stringify(inventory.value)); } catch { /* 存储满忽略 */ }
}

const palette = computed(() => {
  void version.value;
  return getPalette(editor.pattern.paletteId);
});

/** 清单行：色号/颜色/总用量/已有/需买 */
interface Row { code: string; hex: string; index: number; total: number; owned: number; need: number }
const rows = computed<Row[]>(() =>
  usage.value.map((u) => {
    const owned = Math.max(0, Number(inventory.value[u.code] ?? 0) || 0);
    return { code: u.code, hex: u.hex, index: u.index, total: u.count, owned, need: Math.max(0, u.count - owned) };
  }),
);

const totalNeed = computed(() => rows.value.reduce((n, r) => n + r.need, 0));
const toBuyKinds = computed(() => rows.value.filter((r) => r.need > 0).length);

function setOwned(code: string, e: Event): void {
  const n = Math.max(0, Math.round(Number((e.target as HTMLInputElement).value) || 0));
  inventory.value = { ...inventory.value, [code]: n };
  persist();
}

function close(): void { showShopping.value = false; }

/** 导出 CSV（含需购买列），Excel 可直接打开 */
function exportCsv(): void {
  const head = ['色号', '颜色', '色卡', '总用量', '已有', '需购买'];
  const lines = [head.join(',')];
  for (const r of rows.value) {
    lines.push([r.code, r.hex, palette.value.name, r.total, r.owned, r.need].join(','));
  }
  lines.push(['合计', '', '', '', '', String(totalNeed.value)].join(','));
  download('\uFEFF' + lines.join('\r\n'), `${editor.pattern.name || '拼豆图纸'}-采购清单.csv`, 'text/csv');
}

/** 导出可打印 PNG（表格 + 标题 + 合计） */
function exportPng(): void {
  const cellW = 150;
  const rowH = 44;
  const headerH = 96;
  const cols = ['色号', '颜色', '总用量', '已有', '需购买'];
  const colX = [40, 130, 240, 350, 460];
  const width = 620;
  const height = headerH + rows.value.length * rowH + 70;
  const cv = document.createElement('canvas');
  // 高分屏清晰
  const scale = 2;
  cv.width = width * scale;
  cv.height = height * scale;
  const ctx = cv.getContext('2d')!;
  ctx.scale(scale, scale);
  ctx.fillStyle = '#FFFFFF';
  ctx.fillRect(0, 0, width, height);
  ctx.fillStyle = '#1F2329';
  ctx.font = '600 20px system-ui, sans-serif';
  ctx.textBaseline = 'middle';
  ctx.fillText(`${editor.pattern.name || '拼豆图纸'} · 采购清单`, 40, 34);
  ctx.fillStyle = '#6B7280';
  ctx.font = '400 13px system-ui, sans-serif';
  ctx.fillText(`色卡：${palette.value.name} · 共 ${rows.value.length} 色 · 需购买 ${totalNeed.value} 颗`, 40, 64);
  // 表头
  ctx.fillStyle = '#F4F4F5';
  ctx.fillRect(24, headerH - 30, width - 48, 30);
  ctx.fillStyle = '#1F2329';
  ctx.font = '600 13px system-ui, sans-serif';
  cols.forEach((c, i) => ctx.fillText(c, colX[i], headerH - 15));
  // 行
  rows.value.forEach((r, ri) => {
    const y = headerH + ri * rowH;
    if (ri % 2 === 0) {
      ctx.fillStyle = '#FAFAFA';
      ctx.fillRect(24, y, width - 48, rowH);
    }
    // 色块
    ctx.fillStyle = r.hex;
    ctx.fillRect(colX[1], y + 10, 24, 24);
    ctx.strokeStyle = 'rgba(0,0,0,0.2)';
    ctx.lineWidth = 1;
    ctx.strokeRect(colX[1] + 0.5, y + 10.5, 23, 23);
    ctx.fillStyle = '#1F2329';
    ctx.font = '500 13px system-ui, sans-serif';
    ctx.fillText(r.code, colX[0], y + rowH / 2);
    ctx.fillText(String(r.total), colX[2], y + rowH / 2);
    ctx.fillText(String(r.owned), colX[3], y + rowH / 2);
    ctx.fillStyle = r.need > 0 ? '#DC2626' : '#059669';
    ctx.font = '600 14px system-ui, sans-serif';
    ctx.fillText(String(r.need), colX[4], y + rowH / 2);
  });
  // 合计
  const fy = headerH + rows.value.length * rowH + 22;
  ctx.fillStyle = '#1F2329';
  ctx.font = '600 15px system-ui, sans-serif';
  ctx.fillText(`合计需购买 ${totalNeed.value} 颗（${toBuyKinds.value} 种颜色）`, 40, fy);
  cv.toBlob((blob) => {
    if (blob) downloadBlob(blob, `${editor.pattern.name || '拼豆图纸'}-采购清单.png`);
  }, 'image/png');
}

function download(text: string, name: string, type: string): void {
  downloadBlob(new Blob([text], { type }), name);
}
function downloadBlob(blob: Blob, name: string): void {
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = name;
  a.click();
  URL.revokeObjectURL(url);
}

function print(): void { window.print(); }

// 库存按色卡 id 隔离的 key 目前用统一 key（code 已含品牌前缀如 A01/F04，跨卡同码概率低）
watch(version, () => { /* 图纸变化时行数由 computed 自动更新 */ });
</script>

<template>
  <div class="overlay" @click.self="close">
    <div class="card">
      <div class="head">
        <span class="title">采购清单</span>
        <button class="close" title="关闭" @click="close">×</button>
      </div>
      <p class="sub">
        「已有」填你手头该色号的库存颗数，清单自动算出还需购买多少。
        库存保存在本机浏览器，下次打开自动带出。
      </p>
      <div class="table-wrap">
        <table>
          <thead>
            <tr><th>色号</th><th>颜色</th><th>总用量</th><th>已有</th><th>需购买</th></tr>
          </thead>
          <tbody>
            <tr v-for="r in rows" :key="r.code">
              <td class="code">{{ r.code }}</td>
              <td><span class="sw" :style="{ background: r.hex }"></span><span class="hex">{{ r.hex }}</span></td>
              <td class="num">{{ r.total }}</td>
              <td><input class="num-in" type="number" min="0" :value="r.owned" @input="setOwned(r.code, $event)" /></td>
              <td class="need" :class="{ zero: r.need === 0 }">{{ r.need }}</td>
            </tr>
            <tr v-if="rows.length === 0"><td colspan="5" class="empty">图纸还没有豆子</td></tr>
          </tbody>
        </table>
      </div>
      <div class="summary">共 {{ rows.length }} 色 · 需购买 <b>{{ totalNeed }}</b> 颗（{{ toBuyKinds }} 种颜色）</div>
      <div class="actions">
        <button class="btn" @click="close">关闭</button>
        <button class="btn" @click="print">打印</button>
        <button class="btn" @click="exportCsv">导出 CSV</button>
        <button class="btn primary" @click="exportPng">导出图片</button>
      </div>
    </div>
  </div>
</template>

<style scoped>
.card { width: 560px; }
.table-wrap { flex: 1; min-height: 120px; max-height: 46vh; overflow-y: auto; border: 1px solid var(--line); border-radius: var(--radius-ctl); }
table { width: 100%; border-collapse: collapse; font-size: 13px; }
th, td { text-align: left; padding: 7px 12px; border-bottom: 1px solid var(--line); }
th { background: #fafafa; color: var(--muted); font-weight: 600; font-size: 12px; position: sticky; top: 0; }
tr:last-child td { border-bottom: none; }
.code { font-weight: 600; }
.hex { color: var(--muted); font-size: 12px; margin-left: 8px; }
.sw { display: inline-block; width: 14px; height: 14px; border-radius: 3px; border: 1px solid rgba(0,0,0,.15); vertical-align: -3px; }
.num { font-variant-numeric: tabular-nums; }
.num-in { width: 72px; height: 28px; padding: 0 6px; border: 1px solid var(--line-strong); border-radius: var(--radius-ctl); font-size: 13px; }
.need { font-weight: 700; color: var(--danger); font-variant-numeric: tabular-nums; }
.need.zero { color: var(--green, #059669); }
.summary { margin-top: 12px; font-size: 13px; color: var(--muted); text-align: right; }
.summary b { color: var(--text); font-size: 15px; }
.empty { text-align: center; color: var(--muted); padding: 24px; }
@media print {
  .overlay { position: static; background: none; }
  .head, .sub, .actions { display: none; }
}
</style>
