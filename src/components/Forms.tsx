import { useState } from 'react';
import { useField } from '@4js-ai/arc-react';
import type { ReactiveRecord, Session } from '@4js-ai/arc-client';
import { dbToIso, isoToDb } from '../lib';
import { getLang, t } from '../i18n';
import { DEFAULT_LANG } from '../generated/i18n';
import { PAISES } from '../generated/paises';
import { STATUS } from './Albaranes';

type S = Session;

/**
 * Fields of the record forms (albaran.per, cliente.per, desc.per). arc-codegen types the main form
 * of each application (the list); the record windows it does not see are typed here.
 */
export interface RecordFields {
  // albaran.per
    numero: string;
    estado: string;
    cliente: number;
    nombre: string;
    fecha: string;
    importe: number;
    ffacturacion: string;
    fanulacion: string;
  // cliente.per
    codigo: string;
    nif: string;
    direccion: string;
    cpostal: string;
    ciudad: string;
    provincia: string;
    pais: string;
    telefono: string;
    email: string;
    tipo: string;
    latitud: number;
    longitud: number;
  // desc.per
    contexto: string;
    observaciones: string;
}

const rec = (s: Session) => s.fields as unknown as ReactiveRecord<RecordFields>;
type Field = { value: string | null; set: (v: string, o?: { force?: boolean }) => void };

/**
 * A text input bound to a program field. The value travels on every keystroke and is committed
 * (focus pulse) when the input loses the focus, so the program runs its AFTER FIELD block.
 */
function Text({ field, label, readOnly, upper, maxLength, className, list, type, onCommit }: {
  field: Field;
  label: string;
  readOnly?: boolean;
  upper?: boolean;
  maxLength?: number;
  className?: string;
  list?: string;
  type?: string;
  onCommit?: () => void;
}) {
  return (
    <label className="field">
      {label}
      <input
        className={className}
        style={maxLength ? width(maxLength) : undefined}
        readOnly={readOnly}
        maxLength={maxLength}
        list={list}
        type={type}
        value={field.value ?? ''}
        onChange={(e) => field.set(upper ? e.target.value.toUpperCase() : e.target.value)}
        onBlur={() => (onCommit ? onCommit() : field.set(field.value ?? '', { force: true }))}
      />
    </label>
  );
}

/** Width of an input for as many characters as the database column holds. */
const width = (chars: number) => ({ width: `${chars + 2}ch`, maxWidth: '100%' });

/**
 * Number as the program takes it: decimal point, no thousands separator. A lone comma is a decimal
 * comma ("12,5"); with a point as well the commas are thousands separators ("4,693.75").
 */
const num = (v: string) => {
  const s = v.replace(/[^\d.,-]/g, '');
  return s.includes('.') ? s.replace(/,/g, '') : s.replace(',', '.');
};

/**
 * A numeric input bound to a program field. What the user types is kept here and sent when the
 * input loses the focus: the program formats the value it gets, and echoing that format back
 * while typing would rewrite what is being typed.
 */
function NumInput({ field, title, className, chars, readOnly }: { field: { value: number | string | null; set: (v: never, o?: { force?: boolean }) => void }; title?: string; className?: string; chars: number; readOnly?: boolean }) {
  const [draft, setDraft] = useState<string | null>(null);
  return (
    <input
      className={className}
      readOnly={readOnly}
      style={width(chars)}
      inputMode="decimal"
      title={title}
      value={draft ?? (field.value == null ? '' : String(field.value))}
      onChange={(e) => setDraft(e.target.value)}
      onBlur={() => {
        field.set(num(draft ?? String(field.value ?? '')) as never, { force: true });
        setDraft(null);
      }}
    />
  );
}

/** desc.per: observations of an albarán or a customer, with the record they belong to. */
export function Observaciones({ session }: { session: S }) {
  const contexto = useField(rec(session).contexto);
  const texto = useField(rec(session).observaciones);
  return (
    <div className="form">
      <p className="context">
        <span className="muted">{t('desc.contexto')}</span> <strong>{contexto.value}</strong>
      </p>
      <textarea
        rows={8}
        autoFocus
        value={texto.value ?? ''}
        onChange={(e) => texto.set(e.target.value)}
        onBlur={() => texto.set(texto.value, { force: true })}
      />
    </div>
  );
}

// Items of the `pais` COMBOBOX: lib_paises.cargar_paises fills it from the table `paises`; the
// Arc protocol does not carry items, so the UI uses src/generated/paises.ts (same table).
// Items of the `tipo` RADIOGROUP in cliente.per: codes copied here, texts from the .str files.
const TIPOS = [
  { value: 'A', key: 'antiguo' },
  { value: 'N', key: 'nuevo' },
];

/** cliente.per: customer record, with the location of the premises (latitude and longitude). */
export function ClienteForm({ session }: { session: S }) {
  const f = rec(session);
  const codigo = useField(f.codigo);
  const nombre = useField(f.nombre);
  const nif = useField(f.nif);
  const direccion = useField(f.direccion);
  const cpostal = useField(f.cpostal);
  const ciudad = useField(f.ciudad);
  const provincia = useField(f.provincia);
  const pais = useField(f.pais);
  const telefono = useField(f.telefono);
  const email = useField(f.email);
  const tipo = useField(f.tipo);
  const latitud = useField(f.latitud);
  const longitud = useField(f.longitud);
  return (
    <div className="form">
      {/* SERIAL: the database gives it when the customer is saved, so a new customer shows none */}
      {codigo.value && (
        <label className="field">
          {t('cliente.codigo')}
          <input readOnly tabIndex={-1} style={width(10)} value={codigo.value} />
        </label>
      )}
      <Text field={nombre} label={t('cliente.nombre')} maxLength={60} />
      <Text field={nif} label={t('cliente.nif')} maxLength={12} upper />
      <Text field={direccion} label={t('cliente.direccion')} maxLength={80} />
      <div className="field">
        {t('cliente.cpostal')}
        <div className="row">
          <input style={width(5)} maxLength={5} value={cpostal.value ?? ''} onChange={(e) => cpostal.set(e.target.value)} onBlur={() => cpostal.set(cpostal.value, { force: true })} />
          <input style={width(40)} maxLength={40} value={ciudad.value ?? ''} onChange={(e) => ciudad.set(e.target.value)} onBlur={() => ciudad.set(ciudad.value, { force: true })} />
        </div>
      </div>
      <Text field={provincia} label={t('cliente.provincia')} maxLength={25} />
      <label className="field">
        {t('cliente.pais')}
        {/* NOT NULL in the form: no empty option; the form's DEFAULT ("ES") is the initial value */}
        <select style={width(20)} value={pais.value ?? 'ES'} onChange={(e) => pais.set(e.target.value)} onBlur={() => pais.set(pais.value, { force: true })}>
          {(PAISES[getLang()] ?? PAISES[DEFAULT_LANG] ?? []).map((p) => (
            <option key={p.code} value={p.code}>{p.name}</option>
          ))}
        </select>
      </label>
      <Text field={telefono} label={t('cliente.telefono')} maxLength={15} type="tel" />
      <Text field={email} label={t('cliente.email')} maxLength={60} />
      <fieldset className="field">
        <span className="legend">{t('cliente.tipo')}</span>
        {TIPOS.map((tp) => (
          <label key={tp.value} className="inline">
            <input type="radio" name="tipo" checked={tipo.value === tp.value} onChange={() => tipo.set(tp.value, { force: true })} />
            {t(`cliente.tipo.${tp.key}`)}
          </label>
        ))}
      </fieldset>
      <div className="field">
        {t('cliente.latitud')}
        <div className="row">
          <NumInput chars={11} field={latitud} title={t('cliente.latitud.comment')} />
          <span className="legend small">{t('cliente.longitud')}</span>
          <NumInput chars={11} field={longitud} title={t('cliente.longitud.comment')} />
        </div>
      </div>
    </div>
  );
}

/**
 * albaran.per: albarán record. The customer is picked with the program's selection window (the
 * `zoom` action) or typed by code, and the program looks the name up when the code is left. In
 * consultation (`readOnly`: the program offers no `accept`) nothing can be edited. The invoicing and
 * cancellation dates are shown only when the albarán has them.
 */
export function AlbaranForm({ session, readOnly = false }: { session: S; readOnly?: boolean }) {
  const f = rec(session);
  const numero = useField(f.numero);
  const estado = useField(f.estado);
  const cliente = useField(f.cliente);
  const nombre = useField(f.nombre);
  const fecha = useField(f.fecha);
  const importe = useField(f.importe);
  const ffacturacion = useField(f.ffacturacion);
  const fanulacion = useField(f.fanulacion);
  const lang = getLang();
  // a new albarán has no number yet (and is always in state A)
  const nuevo = !numero.value;
  // moves the focus to a field that is not edited, so the program runs the AFTER FIELD of the
  // one that was just left (customer lookup)
  const commit = () => fecha.set(fecha.value, { force: true });

  return (
    <div className="form">
      {/* SERIAL: the database gives it when the albarán is saved, so a new albarán shows none */}
      {!nuevo && (
        <label className="field">
          {t('albaran.numero')}
          <input style={width(10)} readOnly tabIndex={-1} value={numero.value ?? ''} />
        </label>
      )}
      {/* a new albarán is always in state A: the state is not asked, so it is not shown */}
      {!nuevo && (
        <label className="field">
          {t('albaran.estado')}
          <select style={width(12)} disabled={readOnly} value={estado.value ?? 'A'} onChange={(e) => estado.set(e.target.value, { force: true })}>
            {STATUS.map((s) => (
              <option key={s.value} value={s.value}>{t(`albaranes.stat.${s.key}`)}</option>
            ))}
          </select>
        </label>
      )}
      <div className="field">
        {t('albaran.cliente')}
        <div className="row">
          <input
            style={width(10)}
            inputMode="numeric"
            maxLength={10}
            readOnly={readOnly}
            value={cliente.value ?? ''}
            onChange={(e) => cliente.set(e.target.value.replace(/\D/g, '') as never)}
            onBlur={commit}
          />
          {!readOnly && (
            <button type="button" className="zoom" title={t('win.selcliente')} aria-label={t('win.selcliente')} onClick={() => void session.actions.zoom()}>
              …
            </button>
          )}
          <input style={width(60)} readOnly tabIndex={-1} value={nombre.value ?? ''} />
        </div>
      </div>
      <label className="field">
        {t('albaran.fecha')}
        <input
          type="date"
          style={{ width: '11rem' }}
          disabled={readOnly}
          value={dbToIso(fecha.value, lang)}
          onChange={(e) => e.target.value && fecha.set(isoToDb(e.target.value, lang))}
          onBlur={() => fecha.set(fecha.value, { force: true })}
        />
      </label>
      <label className="field">
        {t('albaran.importe')}
        <NumInput chars={13} className="num" field={importe} readOnly={readOnly} />
      </label>
      {ffacturacion.value && (
        <label className="field">
          {t('albaran.ffacturacion')}
          <input style={{ width: '11rem' }} readOnly tabIndex={-1} value={ffacturacion.value} />
        </label>
      )}
      {fanulacion.value && (
        <label className="field">
          {t('albaran.fanulacion')}
          <input style={{ width: '11rem' }} readOnly tabIndex={-1} value={fanulacion.value} />
        </label>
      )}
    </div>
  );
}
