/**
 * React front end for the demo program (main.4gl) through the Arc gateway.
 *
 * The 4GL is a ring MENU (window w1) with two options, albaranes and customers. Each opens a list
 * (DISPLAY ARRAY over the database) that in turn opens a record window, and a window with the
 * observations of the selected row:
 *   w2 albaranes list -> w6 albarán record, w3 observations
 *   w5 customers list -> w4 customer record, w3 observations
 * The top window of the stack decides what to render; every button maps to
 * an action the program currently offers (win.actions[name].enabled), so
 * the UI never fires something the 4GL is not listening for.
 */
import { useEffect, useMemo, useState } from 'react';
import { useGeneroSession, useWindowStack } from '@4js-ai/arc-react';
import type { Session, WindowSnapshot } from '@4js-ai/arc-client';
import { Albaranes as AlbaranesApp } from './generated/albaranes';
import { Clientes as ClientesApp } from './generated/clientes';
import { Portada as PortadaApp } from './generated/portada';
import { Albaranes } from './components/Albaranes';
import { Clientes } from './components/Clientes';
import { AlbaranForm, ClienteForm, Observaciones } from './components/Forms';
import { Modal } from './components/Modal';
import { NOISE, WIN, enabled } from './lib';
import { LANGS, t, type Lang } from './i18n';

type S = Session;

/** Applications of the program (main_<app>.4gl): each one has its own contract and its own session. */
const ENTITIES = { portada: PortadaApp, albaranes: AlbaranesApp, clientes: ClientesApp } as const;
type Tab = keyof typeof ENTITIES;

// Window titles of OPEN WINDOW ... text=%"win.*" in app_demo.4gl; the protocol does not carry them.
const TITLES: Record<string, string> = {
  [WIN.menu]: 'app.titulo',
  [WIN.albaranes]: 'win.albaranes',
  [WIN.albaran]: 'win.albaran',
  [WIN.clientes]: 'win.clientes',
  [WIN.cliente]: 'win.cliente',
  [WIN.desc]: 'win.desc',
  [WIN.selcliente]: 'win.selcliente',
};

/** Windows that list rows (DISPLAY ARRAY): they close with `cancel`, the others accept or cancel. */
const LISTS: string[] = [WIN.albaranes, WIN.clientes];

export function App({ lang, onLang }: { lang: Lang; onLang: (lang: Lang) => void }) {
  const [tab, setTab] = useState<Tab>('portada');
  useEffect(() => {
    document.title = t('app.titulo', lang);
  }, [lang]);
  return (
    <main className="page">
      <header>
        <h1>{t('app.titulo', lang)}</h1>
        <label className="lang">
          {t('ui.idioma', lang)}
          <select value={lang} onChange={(e) => onLang(e.target.value as Lang)}>
            {LANGS.map((l) => (
              <option key={l} value={l}>{l.toUpperCase()}</option>
            ))}
          </select>
        </label>
      </header>
      {/* one session per application: opening another one from the menu closes this program and starts that one */}
      <Entity key={tab} entity={tab} lang={lang} onOpen={setTab} />
    </main>
  );
}

/** One application of the program, driven through its own contract and session. */
function Entity({ entity, lang, onOpen }: { entity: keyof typeof ENTITIES; lang: Lang; onOpen: (tab: Tab) => void }) {
  // one GAS connector per application and language (<app>_<lang>.xcf): the language is its program argument
  const app = useMemo(() => ({ ...ENTITIES[entity], __app: `${ENTITIES[entity].__app}_${lang}` }), [entity, lang]);
  const session = useGeneroSession(app as never) as unknown as S;
  const stack = useWindowStack(session);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    return session.on?.('error', (e) => setError(String((e as { message?: string }).message ?? e)));
  }, [session]);

  const closed = session.state.value.kind === 'closed';
  // closing the list ends the program of that application: back to the menu (as the ring menu did)
  useEffect(() => {
    if (closed && entity !== 'portada') onOpen('portada');
  }, [closed, entity, onOpen]);

  if (!session.sessionId) return <p className="muted">{t('ui.conectando', lang)}</p>;

  const wins = stack.map((e) => e.window);
  const top = wins.at(-1);
  const prompt = [...wins].reverse().find((w) => w.actionPanel?.active && (w.actionPanel.style === 'dialog' || w.actionPanel.style === 'winmsg'));
  // the remarks window and the customer selector are modal: the window it was opened from stays visible underneath
  const modal = (top?.formName === WIN.desc || top?.formName === WIN.selcliente) && wins.length > 1;
  const below = modal ? wins.at(-2) : undefined;
  const fire = (name: string) => void session.actions[name]?.();

  return (
    <>
      {top?.formName !== WIN.menu && <h2 className="title">{t(((below ?? top) && TITLES[(below ?? top)!.formName]) || 'app.titulo', lang)}</h2>}

      {error && <p className="error">{error}</p>}
      {closed && <p className="muted">{t('ui.cerrada', lang)}</p>}
      {below && !closed && <Screen session={session} win={below} onFire={fire} onOpen={onOpen} locked lang={lang} />}
      {top && !closed && (modal ? (
        <div className="overlay" role="dialog" aria-modal="true">
          <div className="modal wide">
            <h3>{t((TITLES[top.formName]) || 'app.titulo', lang)}</h3>
            <Screen session={session} win={top} onFire={fire} onOpen={onOpen} locked={!!prompt} lang={lang} />
          </div>
        </div>
      ) : (
        <Screen session={session} win={top} onFire={fire} onOpen={onOpen} locked={!!prompt} lang={lang} />
      ))}

      <Status wins={wins} lang={lang} />
      {prompt?.actionPanel && <Modal panel={prompt.actionPanel} win={prompt} onFire={fire} />}
    </>
  );
}

function Screen({ session, win, onFire, onOpen, locked, lang }: { session: S; win: WindowSnapshot; onFire: (name: string) => void; onOpen: (tab: Tab) => void; locked: boolean; lang: Lang }) {
  if (win.formName === WIN.menu) {
    // ring menu: one big button per program action. The albaranes and customers options open the
    // application of their own (its tab) instead of running inside this session.
    const names = win.actionPanel?.actions.filter((n) => !NOISE.has(n)) ?? [];
    return (
      <nav className="menu" aria-label={win.actionPanel?.title ?? 'Programa'}>
        <p className="muted">{t('portada.fecha', lang, new Date().toLocaleDateString(lang))}</p>
        <h2>{win.actionPanel?.title}</h2>
        {names.map((n) => (
          <button key={n} disabled={!enabled(win, n)} onClick={() => (n in ENTITIES ? onOpen(n as Tab) : onFire(n))}>
            {win.actions[n]?.label ?? n}
          </button>
        ))}
      </nav>
    );
  }
  const body =
    win.formName === WIN.albaranes ? <Albaranes session={session} win={win} locked={locked} /> :
    win.formName === WIN.clientes ? <Clientes session={session} win={win} locked={locked} /> :
    win.formName === WIN.albaran ? <AlbaranForm session={session} readOnly={!win.actions.accept} /> :
    win.formName === WIN.selcliente ? <Clientes session={session} win={win} locked={locked} selector /> :
    win.formName === WIN.cliente ? <ClienteForm session={session} /> :
    win.formName === WIN.desc ? <Observaciones session={session} /> :
    null;
  const list = LISTS.includes(win.formName);
  return (
    <>
      {body}
      <div className="buttons">
        {list ? (
          <button disabled={locked || !enabled(win, 'cancel')} onClick={() => onFire('cancel')}>
            {t('action.close', lang)}
          </button>
        ) : (
          (['accept', 'cancel'] as const).filter((n) => n === 'cancel' || win.actions.accept).map((n) => (
            <button key={n} className={n === 'accept' ? 'primary' : undefined} disabled={locked || !enabled(win, n)} onClick={() => onFire(n)}>
              {win.actions[n]?.label ?? t(`action.${n}`, lang)}
            </button>
          ))
        )}
      </div>
    </>
  );
}

/** MESSAGE / ERROR text of the program, as a status line. */
function Status({ wins, lang }: { wins: WindowSnapshot[]; lang: Lang }) {
  // the "-F9- Exit" hint of the character mode windows means nothing to this UI
  const msgs = wins.flatMap((w) => w.messages).filter((m) => m.text !== t('msg.salir', lang));
  const last = msgs.at(-1);
  return last ? <p className={`status ${last.severity}`}>{last.text}</p> : null;
}
