'use client';
import { useEffect, useId, useRef, useState } from 'react';
import { ArrowDown2, ArrowUp2 } from 'iconsax-react';

/** A block of text closed to its opening, with "קרא עוד" to open the rest
 *  (the client, 1 Dec): closed, the first paragraph shows, three lines at
 *  most. All of it is in the page as sent — only the screen shows less — so
 *  search engines read it whole. [children] is one element whose children are
 *  the paragraphs and headings. The button goes when there is nothing more to
 *  show; a link reached with the keyboard opens it, so focus never sits out of
 *  sight. */
export function ReadMore({ more, less, className = '', children }: {
  more: string; less: string; className?: string; children: React.ReactNode;
}) {
  const id = useId();
  const box = useRef<HTMLDivElement>(null);
  const [open, setOpen] = useState(false);
  // Until measured, as if there were more: the page arrives closed.
  const [long, setLong] = useState(true);

  useEffect(() => {
    const blocks = box.current?.firstElementChild;
    const first = blocks?.firstElementChild;
    if (!blocks || !first || open) return;
    const fit = () => setLong(blocks.children.length > 1 || first.scrollHeight > first.clientHeight + 2);
    fit();
    const watch = new ResizeObserver(fit);
    watch.observe(first);
    return () => watch.disconnect();
  }, [open]);

  const closed = long && !open;
  const Arrow = open ? ArrowUp2 : ArrowDown2;
  return (
    <div className={className}>
      <div ref={box} id={id} onFocusCapture={() => setOpen(true)}
        className={`[&>*>:first-child]:mt-0 ${closed ? '[&>*>:first-child]:mb-0 [&>*>:first-child]:line-clamp-3 [&>*>:not(:first-child)]:hidden' : ''}`}>
        {children}
      </div>
      {long && (
        <button type="button" onClick={() => setOpen(!open)} aria-expanded={open} aria-controls={id}
          className="mt-1 flex min-h-11 items-center gap-1.5 text-[15px] font-medium text-midblue hover:underline">
          {open ? less : more}
          <Arrow size={16} color="currentColor" />
        </button>
      )}
    </div>
  );
}
