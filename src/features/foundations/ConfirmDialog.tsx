import { Button } from '@/components/ui/button';

import { tx } from '@/i18n/current';
/** Asks before a বাতিল or মুছুন: `থাক` closes, the red button runs it (ADR-0017, ADR-0018). */
export function ConfirmDialog({ title, body, confirm = tx('shell.042'), onCancel, onConfirm }: { title: string; body: string; confirm?: string; onCancel: () => void; onConfirm: () => void }) {
  return <div className="modal-shade" onClick={(event) => { event.stopPropagation(); onCancel(); }}>
    <section className="wizard" role="alertdialog" aria-modal="true" aria-label={title} onClick={(event) => event.stopPropagation()}>
      <div className="wizard-content">
        <h2>{title}</h2>
        <p>{body}</p>
        <div className="staff-actions">
          <Button variant="outline" size="touch" onClick={onCancel}>{tx('shell.043')}</Button>
          <Button variant="destructive" size="touch" onClick={onConfirm}>{confirm}</Button>
        </div>
      </div>
    </section>
  </div>;
}
