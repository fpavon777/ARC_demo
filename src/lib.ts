import type { WindowSnapshot } from '@4js-ai/arc-client';

/** The runtime-default actions that no screen renders as a button of its own. */
export const NOISE = new Set(['help', 'close']);

/** Window names given by `OPEN WINDOW wN` in the 4GL modules. */
export const WIN = {
  menu: 'w1', // app_demo.4gl: start window and ring menu
  albaranes: 'w2', // mant_albaranes.4gl: list
  desc: 'w3', // lib_ui.4gl: observations of an albarán or a customer
  cliente: 'w4', // mant_clientes.4gl: customer record
  clientes: 'w5', // mant_clientes.4gl: list
  albaran: 'w6', // mant_albaranes.4gl: albarán record (also its consultation)
  selcliente: 'w7', // mant_clientes.4gl: modal list to pick a customer
} as const;

/** The first (and here only) list of a window; its AUI name (`list_NN`) is not stable. */
export function firstList(w: WindowSnapshot) {
  const entry = Object.entries(w.lists)[0];
  return entry ? { path: entry[0], list: entry[1] } : null;
}

/** Window action offered right now by the program. */
export const enabled = (w: WindowSnapshot, name: string): boolean => w.actions[name]?.enabled === true;

/**
 * Rows of a list that hold data. The program ships the window that was asked for padded with
 * empty rows when the array is shorter, and counts one row more than it has.
 */
export function realRows<T extends ReadonlyArray<unknown>>(rows: ReadonlyArray<T>): T[] {
  let n = rows.length;
  while (n > 0 && rows[n - 1]!.every((c) => c === null || c === '')) n--;
  return rows.slice(0, n) as T[];
}

/**
 * Order of the dates the program shows and accepts: DBDATE of the GAS connector of each language
 * (scripts/write_xcf.sh). Day first unless the language is listed here.
 */
const MONTH_FIRST = new Set(['en']);

/** Date of the program ("27/10/2026") as the value of an <input type="date"> ("2026-10-27"). */
export function dbToIso(value: string | null | undefined, lang: string): string {
  const m = /^(\d\d)\/(\d\d)\/(\d{4})$/.exec(value ?? '');
  if (!m) return '';
  const [, a, b, y] = m;
  return MONTH_FIRST.has(lang) ? `${y}-${a}-${b}` : `${y}-${b}-${a}`;
}

/** Value of an <input type="date"> as the date the program expects. */
export function isoToDb(iso: string, lang: string): string {
  const m = /^(\d{4})-(\d\d)-(\d\d)$/.exec(iso);
  if (!m) return '';
  const [, y, mo, d] = m;
  return MONTH_FIRST.has(lang) ? `${mo}/${d}/${y}` : `${d}/${mo}/${y}`;
}
