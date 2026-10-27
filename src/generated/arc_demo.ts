/**
 * AUTO-GENERATED Arc contract for `arc_demo` (program modules `app_demo.4gl, lib_idioma.4gl, lib_paises.4gl, lib_ui.4gl, main.4gl, mant_albaranes.4gl, mant_clientes.4gl`,
 * forms: albaranes.per, albaran.per, cliente.per, clientes.per, desc.per, portada.per, selcliente.per).
 *
 * Produced by scripts/generate-contract.mjs - do not edit by hand. `make`
 * regenerates it whenever a .4gl or .per file changes.
 */
import type { ReactiveRecord, Session as ArcSession } from '@4js-ai/arc-client';

export namespace ArcDemo {
  /** Fields of the form currently open, one interface per form. */
  export namespace Forms {
    export interface AlbaranesFields {
      a_numero: string;
      a_estado: string;
      a_cliente: number;
      a_nombre: string;
      a_fecha: string;
      a_importe: number;
      a_obs: string;
    }
    export interface AlbaranFields {
      numero: string;
      estado: string;
      cliente: number;
      nombre: string;
      fecha: string;
      importe: number;
      ffacturacion: string;
      fanulacion: string;
    }
    export interface ClienteFields {
      codigo: string;
      nombre: string;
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
    }
    export interface ClientesFields {
      c_codigo: string;
      c_nombre: string;
      c_ciudad: string;
      c_provincia: string;
      c_telefono: string;
      c_albaranes: number;
      c_obs: string;
    }
    export interface DescFields {
      contexto: string;
      observaciones: string;
    }
    export interface PortadaFields {

    }
    export interface SelclienteFields {
      c_codigo: string;
      c_nombre: string;
    }
  }

  /** Union of all forms: windows are stacked, a field is a field wherever it sits. */
  export interface Fields {
    a_numero: string;
    a_estado: string;
    a_cliente: number;
    a_nombre: string;
    a_fecha: string;
    a_importe: number;
    a_obs: string;
    numero: string;
    estado: string;
    cliente: number;
    nombre: string;
    fecha: string;
    importe: number;
    ffacturacion: string;
    fanulacion: string;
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
    c_codigo: string;
    c_nombre: string;
    c_ciudad: string;
    c_provincia: string;
    c_telefono: string;
    c_albaranes: number;
    c_obs: string;
    contexto: string;
    observaciones: string;
  }

  export type Action = 'albaranes' | 'clientes' | 'sal' | 'yes' | 'no' | 'cancel' | 'alta' | 'modificar' | 'baja' | 'observaciones' | 'consultar' | 'abrir' | 'close' | 'zoom' | 'accept' | 'help';

  export interface Session extends Omit<ArcSession, 'fields' | 'actions'> {
    readonly fields: ReactiveRecord<Fields>;
    readonly actions: Record<Action, () => Promise<void>>;
  }
}

/** Screen records (DISPLAY/INPUT ARRAY lists) and their columns. */
export const ArcDemoLists = {
    s_albaranes: ["a_numero","a_estado","a_cliente","a_nombre","a_fecha","a_importe","a_obs"], // form albaranes
    s_clientes: ["c_codigo","c_nombre","c_ciudad","c_provincia","c_telefono","c_albaranes","c_obs"], // form clientes
    s_selcliente: ["c_codigo","c_nombre"], // form selcliente
} as const;

export const ArcDemo = {
  __app: 'arc_demo',
} as unknown as { __app: string; __session: ArcDemo.Session };
