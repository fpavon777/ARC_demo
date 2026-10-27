import type { Session, WindowSnapshot } from '@4js-ai/arc-client';
import type { ArcDemo } from '../generated/arc_demo';
import { t } from '../i18n';
import { Lista, type Column } from './Lista';

type S = ArcDemo.Session & Session;

/** Items of the `a_estado` COMBOBOX in albaranes.per: codes copied here, texts from the .str files. */
export const STATUS = [
  { value: 'A', key: 'alta' },
  { value: 'B', key: 'bloqueado' },
  { value: 'F', key: 'facturado' },
  { value: 'N', key: 'anulado' },
];

/** Columns of the screen record s_albaranes (albaranes.per). */
const COLUMNS: Column[] = [
  { path: 'a_numero', title: 'albaranes.col.numero', align: 'right' },
  { path: 'a_estado', title: 'albaranes.col.stat', render: (v) => t(`albaranes.stat.${STATUS.find((s) => s.value === v)?.key ?? ''}`) },
  { path: 'a_cliente', title: 'albaranes.col.cliente', align: 'right' },
  { path: 'a_nombre', title: 'albaranes.col.nombre' },
  { path: 'a_fecha', title: 'albaranes.col.fecha' },
  { path: 'a_importe', title: 'albaranes.col.importe', align: 'right' },
  { path: 'a_obs', title: 'lista.col.obs', align: 'center', render: (v) => (v === 'S' ? '✎' : '') },
];

/** albaranes.per: list of the albaranes (DISPLAY ARRAY over s_albaranes). */
export function Albaranes({ session, win, locked }: { session: S; win: WindowSnapshot; locked: boolean }) {
  // double click runs `abrir`: the program modifies the albarán or, when its state does not allow it, consults it
  return <Lista session={session} win={win} columns={COLUMNS} locked={locked} actions={['alta', 'modificar', 'consultar', 'baja', 'observaciones']} dbl="abrir" />;
}
