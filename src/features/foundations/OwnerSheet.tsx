import { useState, type ReactNode } from 'react';
import { X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { useHisab } from './Provider';
import { ownerError, ownerReady } from './owner-edit';

import { tx } from '@/i18n/current';
/** The owner's edit sheets (ADR-0017–0019): a `.wizard` dialog, and one save that checks online, sync and outbox first. */
export function Sheet({ title, onClose, children }: { title: string; onClose: () => void; children: ReactNode }) {
  return <div className="modal-shade" onClick={(event) => { event.stopPropagation(); onClose(); }}>
    <section className="wizard" role="dialog" aria-modal="true" aria-label={title} onClick={(event) => event.stopPropagation()}>
      <div className="wizard-header"><h2>{title}</h2><Button variant="ghost" size="touch" aria-label={tx('core.028')} onClick={onClose}><X /></Button></div>
      <div className="wizard-content staff-fields">{children}</div>
    </section>
  </div>;
}

/** Runs one owner change: online, synced, empty outbox (ADR-0017), then [send]. Returns the error to show, or ''. */
export function useOwnerSave() {
  const { online, syncNow } = useHisab();
  const [busy, setBusy] = useState(false);
  return { busy, save: async (send: () => Promise<unknown>, repaid = '') => {
    if (busy) return '';
    setBusy(true);
    try {
      const why = await ownerReady({ online, syncNow });
      if (why) return why;
      await send();
      return '';
    } catch (cause) { return ownerError(cause, repaid); } finally { setBusy(false); }
  } };
}

