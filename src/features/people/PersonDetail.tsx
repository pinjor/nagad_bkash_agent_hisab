import { useState } from 'react';
import { Pencil, Trash2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { ConfirmDialog } from '../foundations/ConfirmDialog';
import { seedPockets } from '../foundations/db';
import { number, taka } from '../foundations/money';
import { useHisab } from '../foundations/Provider';
import { PocketMark } from '../foundations/PocketMark';
import { deletePerson, ownerError, ownerReady, voidLoan, voidRepayment } from '../foundations/owner-edit';
import { LoanEdit, PersonEdit } from './KhataEdit';
import { repayments, stamp, statusText, wrote, type Loan, type PersonGroup } from './khata-shared';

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
      done('বাতিল হয়েছে');
      after?.();
    } catch (cause) { setError(ownerError(cause)); }
  }
  const allRepayments = group.loans.reduce((sum, loan) => sum + repayments(loan).length, 0);
  const askPerson = () => setAsk({ title: `${group.name} কে মুছবেন?`, body: `${number(group.loans.length, digits)}টি ধার আর ${number(allRepayments, digits)}টি ফেরত বাতিল হবে। টাকা পকেটে ফিরে যাবে।`, run: () => deletePerson(group.id), after: onGone });
  const askLoan = (loan: Loan) => {
    const n = repayments(loan).length;
    setAsk({ title: 'এই ধার বাতিল করবেন?', body: n ? `এর ${number(n, digits)}টি ফেরতও বাতিল হবে। টাকা পকেটে ফিরে যাবে।` : 'টাকা পকেটে ফিরে যাবে।', run: () => voidLoan(loan.id) });
  };
  const askRepay = (id: string) => setAsk({ title: 'এই ফেরত বাতিল করবেন?', body: 'বাকি আবার বাড়বে।', run: () => voidRepayment(id) });
  const tools = (edit: string, remove: string, onEdit: () => void, onRemove: () => void) => <div className="staff-actions khata-owner">
    <Button variant="outline" size="touch" aria-label={edit} onClick={() => { setNote(''); setError(''); onEdit(); }}><Pencil />এডিট</Button>
    <Button variant="outline" size="touch" className="staff-off-button" aria-label={remove} onClick={() => { setNote(''); setError(''); onRemove(); }}><Trash2 />মুছুন</Button>
  </div>;
  return <div className="khata-detail">
    <header className="khata-detail-head"><h2>{group.name}</h2><p>{group.phone || 'ফোন নেই'}</p><p>খাতায় যোগ করেছেন {wrote(group.writer)}</p></header>
    {owner && !pending && tools('মানুষ এডিট', 'মানুষ মুছুন', () => setEditing('person'), askPerson)}
    {note && <p className="line-done" role="status">{note}</p>}
    {error && <p className="form-error" role="alert">{error}</p>}
    {group.loans.length === 0 && <p className="khata-empty">এই নামে এখনো ধার নেই।</p>}
    {group.loans.map((loan) => {
      const way = loan.direction === 'lend' ? 'আমি দিয়েছি' : 'আমি নিয়েছি';
      const pocketName = seedPockets.find((item) => item.id === loan.pocket_id)?.name_bn ?? 'পকেট';
      const changeable = owner && !loan.pending;
      return <section className="khata-loan-detail" key={loan.id} data-loan={loan.id}>
        <p className={`loan-way ${loan.direction}`}>{way}</p>
        <p className="khata-status">{statusText(loan)}</p>
        <p className="loan-left"><span>এখন বাকি</span><strong className={loan.direction === 'lend' ? 'money-gave' : 'money-took'}>{taka(loan.remaining_paisa, digits)}</strong></p>
        <div className="khata-facts">
          <div className="khata-fact"><span>মোট ছিল</span><b>{taka(loan.principal_paisa, digits)}</b></div>
          <div className="khata-fact"><span>পকেট</span><b><PocketMark id={loan.pocket_id} />{pocketName}</b></div>
          <div className="khata-fact"><span>কবে খোলা</span><b>{stamp(loan.opened_at)}</b></div>
          <div className="khata-fact"><span>কবে ফেরত আশা</span><b>{loan.due_at ? stamp(loan.due_at) : 'দিন ঠিক নেই'}</b></div>
          <div className="khata-fact"><span>কে লিখেছে</span><b>{wrote(loan.writer)}</b></div>
        </div>
        {changeable && tools('ধার এডিট', 'ধার মুছুন', () => setEditing(loan), () => askLoan(loan))}
        <h3>যা হয়েছে</h3>
        <ul className="khata-story">{loan.events.map((event) => <li key={event.id}><span>{event.type === 'open' ? (loan.direction === 'lend' ? 'শুরুতে দিয়েছি' : 'শুরুতে নিয়েছি') : (loan.direction === 'lend' ? 'ফেরত পেয়েছি' : 'ফেরত দিয়েছি')}<small>{stamp(event.at)} · {wrote(event.writer)}</small></span><b>{taka(event.amount_paisa, digits)}</b>{changeable && event.type === 'repayment' && <Button variant="ghost" size="sm" className="story-void" aria-label="ফেরত মুছুন" onClick={() => askRepay(event.id)}><Trash2 /></Button>}</li>)}</ul>
        {owner && loan.status !== 'closed' && !loan.pending && <div className="repay-row"><label><span>কত টাকা ফিরে এল<i className="need" aria-hidden>*</i></span><input className="text-input" aria-label="কত টাকা ফিরে এল" placeholder="যেমন ১০০" inputMode="decimal" value={repay[loan.id] ?? ''} onChange={(event) => onRepay(loan.id, event.target.value)} /></label><Button variant="outline" size="touch" onClick={() => onPay(loan)}>{loan.direction === 'lend' ? 'ফেরত পেয়েছি' : 'ফেরত দিয়েছি'}</Button></div>}
      </section>;
    })}
    {editing === 'person' && <PersonEdit person={group} onSaved={() => { setEditing(null); done('বদলানো হয়েছে'); }} onClose={() => setEditing(null)} />}
    {editing && editing !== 'person' && <LoanEdit loan={editing} onSaved={() => { setEditing(null); done('বদলানো হয়েছে'); }} onClose={() => setEditing(null)} />}
    {ask && <ConfirmDialog title={ask.title} body={ask.body} onCancel={() => setAsk(null)} onConfirm={confirm} />}
  </div>;
}
