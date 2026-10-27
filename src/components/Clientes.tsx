import type { Session, WindowSnapshot } from '@4js-ai/arc-client';
import type { ArcDemo } from '../generated/arc_demo';
import { Lista, type Column } from './Lista';

type S = ArcDemo.Session & Session;

/** Columns of the screen record s_clientes (clientes.per); the first two are those of s_selcliente (selcliente.per). */
const COLUMNS: Column[] = [
  { path: 'c_codigo', title: 'clientes.col.codigo', align: 'right' },
  { path: 'c_nombre', title: 'clientes.col.nombre' },
  { path: 'c_ciudad', title: 'clientes.col.ciudad' },
  { path: 'c_provincia', title: 'clientes.col.provincia' },
  { path: 'c_telefono', title: 'clientes.col.telefono' },
  { path: 'c_albaranes', title: 'clientes.col.albaranes', align: 'right' },
  { path: 'c_obs', title: 'lista.col.obs', align: 'center', render: (v) => (v === 'S' ? '✎' : '') },
];

/** clientes.per: list of the customers (DISPLAY ARRAY over s_clientes). */
export function Clientes({ session, win, locked, selector }: { session: S; win: WindowSnapshot; locked: boolean; selector?: boolean }) {
  // as a selector (modal list opened from an albarán) there are no maintenance buttons and a double click accepts
  return selector
    ? <Lista session={session} win={win} columns={COLUMNS.slice(0, 2)} locked={locked} actions={[]} dbl="accept" />
    : <Lista session={session} win={win} columns={COLUMNS} locked={locked} />;
}
