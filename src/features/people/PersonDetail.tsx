import { useState } from 'react';
import { Pencil, Trash2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { ConfirmDialog } from '../foundations/ConfirmDialog';
import { number, taka } from '../foundations/money';
import { useHisab } from '../foundations/Provider';
import { PocketMark } from '../foundations/PocketMark';
import { deletePerson, ownerError, ownerReady, voidLoan, voidRepayment } from '../foundations/owner-edit';
import { LoanEdit, PersonEdit } from './KhataEdit';
import { repayments, stamp, statusText, wrote, type Loan, type PersonGroup } from './khata-shared';

import { tx } from '@/i18n/current';
import { pocketLabel } from '../foundations/pocket-label';
interface Ask { title: string; body: string; run: () => Promise<unknown>; after?: () => void }

/** One person's খাতা page. The owner gets এডিট / মুছুন for the person, each loan and each repayment (ADR-0018). */
export function PersonDetail({ group, pending, repay, onRepay, onPay, onChanged, onGone }: {
  group: PersonGroup; pending: boolean; repay: Record<string, string>; onRepay: (loanId: string, value: string) => void;
  onPay: (loan: Loan) => void; onChanged: () => void; onGone: () => void;
}) {
  const { settings, role, online, syncNow } = useHisab();
  const digits = settings?.digits;
  const owner = role === 'admin';
  const [ask, setAsk] = useState<Ask | null>(null);
  const [editing, setEditing] = useState<'person' | Loan | null>(null);
  const [note, setNote] = useState('');
  const [error, setError] = useState('');
  const done = (text: string) => { setNote(text); setError(''); onChanged(); void syncNow(); };
  async function confirm() {
    if (!ask) return;
    const { run, after } = ask;
    setAsk(null); setNote(''); setError('');
    try {
      const why = await ownerReady({ online, syncNow });
      if (why) { setError(why); return; }
      await run();
      done(tx('khata.058'));
      after?.();
    } catch (cause) { setError(ownerError(cause)); }
  }
  const allRepayments = group.loans.reduce((sum, loan) => sum + repayments(loan).length, 0);
  const askPerson = () => setAsk({ title: tx('khata.059', { name: group.name }), body: tx('khata.060', { p: number(group.loans.length, digits), p2: number(allRepayments, digits) }), run: () => deletePerson(group.id), after: onGone });
  const askLoan = (loan: Loan) => {
    const n = repayments(loan).length;
    setAsk({ title: tx('khata.061'), body: n ? tx('khata.062', { p: number(n, digits) }) : tx('khata.063'), run: () => voidLoan(loan.id) });
  };
  const askRepay = (id: string) => setAsk({ title: tx('khata.064'), body: tx('khata.065'), run: () => voidRepayment(id) });
  const tools = (edit: string, remove: string, onEdit: () => void, onRemove: () => void) => <div className="staff-actions khata-owner">
    <Button variant="outline" size="touch" aria-label={edit} onClick={() => { setNote(''); setError(''); onEdit(); }}><Pencil />{tx('khata.052')}</Button>
    <Button variant="outline" size="touch" className="staff-off-button" aria-label={remove} onClick={() => { setNote(''); setError(''); onRemove(); }}><Trash2 />{tx('shell.042')}</Button>
  </div>;
  return <div className="khata-detail">
    <header className="khata-detail-head"><h2>{group.name}</h2><p>{group.phone || tx('khata.007')}</p><p>{tx('khata.008', { p: wrote(group.writer) })}</p></header>
    {owner && !pending && tools(tx('khata.053'), tx('khata.066'), () => setEditing('person'), askPerson)}
    {note && <p className="line-done" role="status">{note}</p>}
    {error && <p className="form-error" role="alert">{error}</p>}
    {group.loans.length === 0 && <p className="khata-empty">{tx('khata.009')}</p>}
    {group.loans.map((loan) => {
      const way = loan.direction === 'lend' ? tx('khata.032') : tx('khata.033');
      const pocket = pocketLabel(loan.pocket_id);
      const changeable = owner && !loan.pending;
      return <section className="khata-loan-detail" key={loan.id} data-loan={loan.id}>
        <p className={`loan-way ${loan.direction}`}>{way}</p>
        <p className="khata-status">{statusText(loan)}</p>
        <p className="loan-left"><span>{tx('khata.010')}</span><strong className={loan.direction === 'lend' ? 'money-gave' : 'money-took'}>{taka(loan.remaining_paisa, digits)}</strong></p>
        <div className="khata-facts">
          <div className="khata-fact"><span>{tx('khata.011')}</span><b>{taka(loan.principal_paisa, digits)}</b></div>
          <div className="khata-fact"><span>{tx('home.011')}</span><b><PocketMark id={loan.pocket_id} />{pocket}</b></div>
          <div className="khata-fact"><span>{tx('khata.012')}</span><b>{stamp(loan.opened_at)}</b></div>
          <div className="khata-fact"><span>{tx('khata.013')}</span><b>{loan.due_at ? stamp(loan.due_at) : tx('khata.004')}</b></div>
          <div className="khata-fact"><span>{tx('khata.014')}</span><b>{wrote(loan.writer)}</b></div>
        </div>
        {changeable && tools(tx('khata.055'), tx('khata.067'), () => setEditing(loan), () => askLoan(loan))}
        <h3>{tx('khata.015')}</h3>
        <ul className="khata-story">{loan.events.map((event) => <li key={event.id}><span>{event.type === 'open' ? (loan.direction === 'lend' ? tx('khata.016') : tx('khata.017')) : (loan.direction === 'lend' ? tx('khata.020') : tx('khata.021'))}<small>{stamp(event.at)} · {wrote(event.writer)}</small></span><b>{taka(event.amount_paisa, digits)}</b>{changeable && event.type === 'repayment' && <Button variant="ghost" size="sm" className="story-void" aria-label={tx('khata.068')} onClick={() => askRepay(event.id)}><Trash2 /></Button>}</li>)}</ul>
        {owner && loan.status !== 'closed' && !loan.pending && <div className="repay-row"><label><span>{tx('khata.018')}<i className="need" aria-hidden>*</i></span><input className="text-input" aria-label={tx('khata.018')} placeholder={tx('khata.019')} inputMode="decimal" value={repay[loan.id] ?? ''} onChange={(event) => onRepay(loan.id, event.target.value)} /></label><Button variant="outline" size="touch" onClick={() => onPay(loan)}>{loan.direction === 'lend' ? tx('khata.020') : tx('khata.021')}</Button></div>}
      </section>;
    })}
    {editing === 'person' && <PersonEdit person={group} onSaved={() => { setEditing(null); done(tx('khata.057')); }} onClose={() => setEditing(null)} />}
    {editing && editing !== 'person' && <LoanEdit loan={editing} onSaved={() => { setEditing(null); done(tx('khata.057')); }} onClose={() => setEditing(null)} />}
    {ask && <ConfirmDialog title={ask.title} body={ask.body} onCancel={() => setAsk(null)} onConfirm={confirm} />}
  </div>;
}
