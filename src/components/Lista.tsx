import { useEffect, useRef, useState, type ReactNode } from 'react';
import { useDialogState } from '@4js-ai/arc-react';
import type { Session, WindowSnapshot } from '@4js-ai/arc-client';
import { enabled, firstList, realRows } from '../lib';
import { t } from '../i18n';

type S = Session;

/** Rows requested from the program at once: the whole array, so the browser can scroll through it. */
const PAGE_SIZE = 5000;

export interface Column {
  /** Name of the list column (field of the screen record in the .per). */
  path: string;
  /** Key of the header text in the .str files. */
  title: string;
  /** Text shown for a cell of a row that is not selected. */
  render?: (cell: string) => ReactNode;
  align?: 'right' | 'center';
}

/** Actions of the program offered as buttons above a list unless the list says otherwise. */
const ACTIONS = ['alta', 'modificar', 'baja', 'observaciones'];

/**
 * A DISPLAY ARRAY of the program: the rows, the actions it offers for them (new, modify, delete,
 * observations) and the cursor. Clicking a row moves the program's cursor; double click modifies it,
 * and clicking a header sorts the array.
 */
export function Lista({ session, win, columns, locked, actions = ACTIONS, dbl = 'modificar' }: {
  session: S;
  win: WindowSnapshot;
  columns: Column[];
  locked: boolean;
  /** Action buttons shown above the list (those the program offers for the current row are enabled). */
  actions?: string[];
  /** Action fired by a double click on a row. */
  dbl?: string;
}) {
  const found = firstList(win);
  const state = useDialogState(session);
  const table = useRef<HTMLDivElement>(null);
  const [sort, setSort] = useState<{ col: number; dir: 'asc' | 'desc' } | null>(null);

  const listPath = found?.path;
  const size = found?.list.size;
  const cursorNow = state.kind === 'displayArray' ? state.rowIndex : (found?.list.cursor ?? 0);

  // Ask for the whole array once the program is running the dialog (before that it ignores the
  // request) and every time the number of rows changes (new / delete): the window the program
  // ships does not follow those changes by itself.
  const ready = state.kind === 'displayArray';
  useEffect(() => {
    if (!listPath || !ready) return;
    session.setListCursor(listPath, cursorNow ?? 0, { pageSize: PAGE_SIZE });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [listPath, size, ready, session]);

  // Keep the current row visible while moving through the list.
  useEffect(() => {
    table.current?.querySelector('tr.current')?.scrollIntoView({ block: 'nearest' });
  }, [cursorNow]);

  if (!found || found.list.kind !== 'list') return <p className="muted">{t('ui.cargando')}</p>;
  const { path, list } = found;
  const idx = (name: string) => list.columns.indexOf(name);
  const rows = realRows(list.rows);
  const cursor = list.cursor ?? cursorNow;

  const sortBy = (col: number) => {
    if (locked) return;
    const dir = sort?.col === col && sort.dir === 'asc' ? 'desc' : 'asc';
    setSort({ col, dir });
    session.setListSort(path, col, dir);
  };
  const fire = (name: string) => void session.actions[name as never]?.();

  return (
    <>
      <div className="toolbar">
        {/* an action the program does not offer for the current row is not shown */}
        {actions.filter((a) => enabled(win, a)).map((a) => (
          <button key={a} disabled={locked} onClick={() => fire(a)}>
            {win.actions[a]?.label ?? a}
          </button>
        ))}
        <span className="muted count">{t('ui.registros', undefined, Math.max(0, rows.length))}</span>
      </div>
      <div className="scroll" ref={table}>
        <table className="grid">
          <thead>
            <tr>
              {columns.map((c) => {
                const i = idx(c.path);
                return (
                  <th key={c.path} className={[c.align, locked ? 'locked' : ''].join(' ').trim() || undefined} title={locked ? undefined : t('ui.ordenar')} onClick={() => sortBy(i)}>
                    {t(c.title)}
                    {sort?.col === i && <span aria-hidden> {sort.dir === 'asc' ? '▲' : '▼'}</span>}
                  </th>
                );
              })}
            </tr>
          </thead>
          <tbody>
            {rows.map((row, r) => {
              // `rows` is a window of the array starting at `offset`; `cursor` is absolute
              const abs = (list.offset ?? 0) + r;
              const current = abs === cursor;
              return (
                <tr
                  key={abs}
                  className={current ? 'current' : undefined}
                  onClick={() => !locked && !current && session.setListCursor(path, abs)}
                  onDoubleClick={() => {
                    if (locked) return;
                    if (!current) session.setListCursor(path, abs);
                    fire(dbl);
                  }}
                >
                  {columns.map((c) => {
                    const cell = String(row[idx(c.path)] ?? '');
                    return (
                      <td key={c.path} className={c.align}>
                        {c.render ? c.render(cell) : cell}
                      </td>
                    );
                  })}
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>
    </>
  );
}
