"use client";

import { useState, type ReactNode } from "react";
import { AlertTriangle } from "lucide-react";

export function ConfirmActionForm({ action, children, title, description, triggerLabel = "Continue", confirmLabel = "Confirm", className, buttonClassName, disabled }: { action: (formData: FormData) => void | Promise<void>; children: ReactNode; title: string; description: string; triggerLabel?: string; confirmLabel?: string; className?: string; buttonClassName?: string; disabled?: boolean }) {
  const [show, setShow] = useState(false);
  return <>
    <form action={action} className={className} onSubmit={(event) => { if (!show) { event.preventDefault(); setShow(true); } }}>
      {children}
      <button type="submit" className={buttonClassName} disabled={disabled}>{triggerLabel}</button>
    </form>
    {show && <div className="confirm-overlay" role="presentation" onMouseDown={(event) => { if (event.target === event.currentTarget) setShow(false); }}><section className="confirm-dialog" role="alertdialog" aria-modal="true" aria-labelledby="confirm-title" aria-describedby="confirm-description"><span className="confirm-icon"><AlertTriangle size={20} /></span><h2 id="confirm-title">{title}</h2><p id="confirm-description">{description}</p><div className="confirm-actions"><button type="button" className="button button-quiet" onClick={() => setShow(false)}>Cancel</button><button type="button" className="button button-danger" onClick={(event) => { const form = event.currentTarget.closest(".confirm-overlay")?.previousElementSibling; if (form instanceof HTMLFormElement) form.requestSubmit(); }}>{confirmLabel}</button></div></section></div>}
  </>;
}
