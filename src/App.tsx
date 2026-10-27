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
import { ArcDemo } from './generated/arc_demo';
import { Albaranes } from './components/Albaranes';
import { Clientes } from './components/Clientes';
import { AlbaranForm, ClienteForm, Observaciones } from './components/Forms';
import { Modal } from './components/Modal';
import { NOISE, WIN, enabled } from './lib';
import { LANGS, t, type Lang } from './i18n';

type S = ArcDemo.Session & Session;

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
  // one GAS connector per language (<app>_<lang>.xcf): the language is its program argument
  const app = useMemo(() => ({ ...ArcDemo, __app: `${ArcDemo.__app}_${lang}` }), [lang]);
  const session = useGeneroSession(app) as unknown as S;
  const stack = useWindowStack(session);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    document.title = t('app.titulo', lang);
    return session.on?.('error', (e) => setError(String((e as { message?: string }).message ?? e)));
  }, [session]);

  if (!session.sessionId) return <p className="muted page">{t('ui.conectando', lang)}</p>;

  const wins = stack.map((e) => e.window);
  const top = wins.at(-1);
  const prompt = [...wins].reverse().find((w) => w.actionPanel?.active && (w.actionPanel.style === 'dialog' || w.actionPanel.style === 'winmsg'));
  // the remarks window and the customer selector are modal: the window it was opened from stays visible underneath
  const modal = (top?.formName === WIN.desc || top?.formName === WIN.selcliente) && wins.length > 1;
  const below = modal ? wins.at(-2) : undefined;
  const closed = session.state.value.kind === 'closed';
  const fire = (name: string) => void session.actions[name]?.();

  return (
    <main className="page">
      <header>
        <h1>{t(((below ?? top) && TITLES[(below ?? top)!.formName]) || 'app.titulo', lang)}</h1>
        {top?.formName === WIN.menu && <span className="muted">{t('portada.fecha', lang, new Date().toLocaleDateString(lang))}</span>}
        <label className="lang">
          {t('ui.idioma', lang)}
          <select value={lang} onChange={(e) => onLang(e.target.value as Lang)}>
            {LANGS.map((l) => (
              <option key={l} value={l}>{l.toUpperCase()}</option>
            ))}
          </select>
        </label>
      </header>

      {error && <p className="error">{error}</p>}
      {closed && <p className="muted">{t('ui.cerrada', lang)}</p>}
      {below && !closed && <Screen session={session} win={below} onFire={fire} locked lang={lang} />}
      {top && !closed && (modal ? (
        <div className="overlay" role="dialog" aria-modal="true">
          <div className="modal wide">
            <h3>{t((TITLES[top.formName]) || 'app.titulo', lang)}</h3>
            <Screen session={session} win={top} onFire={fire} locked={!!prompt} lang={lang} />
          </div>
        </div>
      ) : (
        <Screen session={session} win={top} onFire={fire} locked={!!prompt} lang={lang} />
      ))}

      <Status wins={wins} lang={lang} />
      {prompt?.actionPanel && <Modal panel={prompt.actionPanel} win={prompt} onFire={fire} />}
    </main>
  );
}

function Screen({ session, win, onFire, locked, lang }: { session: S; win: WindowSnapshot; onFire: (name: string) => void; locked: boolean; lang: Lang }) {
  if (win.formName === WIN.menu) {
    // ring menu: one big button per program action
    const names = win.actionPanel?.actions.filter((n) => !NOISE.has(n)) ?? [];
    return (
      <nav className="menu" aria-label={win.actionPanel?.title ?? 'Programa'}>
        <h2>{win.actionPanel?.title}</h2>
        {names.map((n) => (
          <button key={n} disabled={!enabled(win, n)} onClick={() => onFire(n)}>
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
