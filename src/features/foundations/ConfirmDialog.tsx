import { Button } from '@/components/ui/button';

/** Asks before a বাতিল or মুছুন: `থাক` closes, the red button runs it (ADR-0017, ADR-0018). */
export function ConfirmDialog({ title, body, confirm = 'মুছুন', onCancel, onConfirm }: { title: string; body: string; confirm?: string; onCancel: () => void; onConfirm: () => void }) {
  return <div className="modal-shade" onClick={(event) => { event.stopPropagation(); onCancel(); }}>
    <section className="wizard" role="alertdialog" aria-modal="true" aria-label={title} onClick={(event) => event.stopPropagation()}>
      <div className="wizard-content">
        <h2>{title}</h2>
        <p>{body}</p>
        <div className="staff-actions">
          <Button variant="outline" size="touch" onClick={onCancel}>থাক</Button>
          <Button variant="destructive" size="touch" onClick={onConfirm}>{confirm}</Button>
        </div>
      </div>
    </section>
  </div>;
}
