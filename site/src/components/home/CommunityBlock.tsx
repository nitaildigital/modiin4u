import Link from 'next/link';
import { href } from '@/lib/seo';
import { ownPhoto } from '@/lib/photos';
import type { HomeCommunity } from '@/lib/data/home';

/** The residents' Facebook group on the home page (the client, 10 Dec): the
 *  home builder's `community` block — its heading, the summary and picture
 *  of the article about the group, a direct link to the group and one to
 *  the article. On the desktop a card with the picture beside the words, on
 *  a phone the picture over them. Nothing when the panel has it off. */
export function CommunityBlock({ block, phone = false }: { block: HomeCommunity | null; phone?: boolean }) {
  if (!block) return null;
  const pic = block.image ? (ownPhoto(block.image, phone ? 800 : 600) ?? block.image) : null;
  return (
    <section className={phone ? 'mt-8 px-4' : 'wrap mt-20'}>
      <div className={`overflow-hidden rounded-xl border border-line bg-white ${phone ? '' : 'flex items-stretch'}`}>
        {pic && (
          <img src={pic} alt="" loading="lazy"
            className={phone ? 'h-[180px] w-full object-cover' : 'w-[360px] shrink-0 object-cover'} />
        )}
        <div className={phone ? 'p-4' : 'flex min-w-0 flex-1 flex-col justify-center p-8'}>
          <h2 className={phone
            ? 'text-base font-semibold leading-[1.21] text-[#1F1F1F]'
            : 'font-nunito text-[28px] font-semibold leading-[1.22] text-midblue'}>{block.title}</h2>
          {block.text && <p className={`mt-2.5 text-gray-text ${phone ? 'line-clamp-4 text-sm' : 'max-w-[760px] text-base leading-relaxed'}`}>{block.text}</p>}
          <div className={`flex flex-wrap items-center gap-3 ${phone ? 'mt-4' : 'mt-6'}`}>
            <a href={block.groupUrl} target="_blank" rel="noopener"
              className="flex h-10 items-center rounded-[60px] bg-midblue px-5 text-sm font-medium text-white hover:bg-midblue/90">
              {block.groupLabel}
            </a>
            {block.articleHref && block.articleLabel && (
              <Link prefetch={false} href={href(block.articleHref)}
                className="flex h-10 items-center rounded-[60px] border border-midblue px-5 text-sm font-medium text-midblue hover:bg-midblue/5">
                {block.articleLabel}
              </Link>
            )}
          </div>
        </div>
      </div>
    </section>
  );
}
