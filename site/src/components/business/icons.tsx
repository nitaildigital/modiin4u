/* The app's own marks for the business page (assets/web/news/share_*.svg,
   stat_share.svg, assets/icons/m_food_direction.svg, m_municipal_parks.svg),
   drawn inline: public/ is shared and these are not copied there. */

type P = { size?: number; className?: string };

export function WhatsAppMark({ size = 20, className }: P) {
  return (
    <svg width={size} height={size} viewBox="0 0 32 32" fill="none" className={className} aria-hidden>
      <path d="M16.003 4.00004H15.997C9.3805 4.00004 4 9.38204 4 16C4 18.625 4.846 21.058 6.2845 23.0335L4.789 27.4915L9.4015 26.017C11.299 27.274 13.5625 28 16.003 28C22.6195 28 28 22.6165 28 16C28 9.38354 22.6195 4.00004 16.003 4.00004Z" fill="#4CAF50" />
      <path d="M23.7603 21.495C23.4386 22.4033 22.162 23.1567 21.1436 23.3767C20.447 23.525 19.537 23.6433 16.4736 22.3733C12.5553 20.75 10.032 16.7683 9.83529 16.51C9.64695 16.2517 8.25195 14.4017 8.25195 12.4883C8.25195 10.575 9.22362 9.64335 9.61529 9.24335C9.93695 8.91501 10.4686 8.76501 10.9786 8.76501C11.1436 8.76501 11.292 8.77335 11.4253 8.78001C11.817 8.79668 12.0136 8.82002 12.272 9.43835C12.5936 10.2133 13.377 12.1267 13.4703 12.3233C13.5653 12.52 13.6603 12.7867 13.527 13.045C13.402 13.3117 13.292 13.43 13.0953 13.6567C12.8986 13.8833 12.712 14.0567 12.5153 14.3C12.3353 14.5117 12.132 14.7383 12.3586 15.13C12.5853 15.5133 13.3686 16.7917 14.522 17.8183C16.0103 19.1433 17.217 19.5667 17.6486 19.7467C17.9703 19.88 18.3536 19.8483 18.5886 19.5983C18.887 19.2767 19.2553 18.7433 19.6303 18.2183C19.897 17.8417 20.2336 17.795 20.587 17.9283C20.947 18.0533 22.852 18.995 23.2436 19.19C23.6353 19.3867 23.8936 19.48 23.9886 19.645C24.082 19.81 24.082 20.585 23.7603 21.495Z" fill="#FAFAFA" />
    </svg>
  );
}

export function FacebookMark({ size = 22, className }: P) {
  return (
    <svg width={size * 0.54} height={size} viewBox="0 0 13.792 25.568" fill="none" className={className} aria-hidden>
      <path d="M3.84 14.432C3.744 14.432 1.632 14.432 0.672 14.432C0.16 14.432 0 14.24 0 13.76C0 12.48 0 11.168 0 9.888C0 9.376 0.192 9.216 0.672 9.216H3.84C3.84 9.12 3.84 7.264 3.84 6.4C3.84 5.12 4.064 3.904 4.704 2.784C5.376 1.632 6.336 0.864 7.552 0.416C8.352 0.128 9.152 0 10.016 0H13.152C13.6 0 13.792 0.192 13.792 0.64V4.288C13.792 4.736 13.6 4.928 13.152 4.928C12.288 4.928 11.424 4.928 10.56 4.96C9.696 4.96 9.248 5.376 9.248 6.272C9.216 7.232 9.248 8.16 9.248 9.152H12.96C13.472 9.152 13.664 9.344 13.664 9.856V13.728C13.664 14.24 13.504 14.4 12.96 14.4C11.808 14.4 9.344 14.4 9.248 14.4V24.832C9.248 25.376 9.088 25.568 8.512 25.568C7.168 25.568 5.856 25.568 4.512 25.568C4.032 25.568 3.84 25.376 3.84 24.896C3.84 21.536 3.84 14.528 3.84 14.432Z" fill="#1877F2" />
    </svg>
  );
}

export function XMark({ size = 22, className }: P) {
  return (
    <svg width={size} height={size} viewBox="0 0 32 32" fill="none" className={className} aria-hidden>
      <path d="M16.8707 15.556 22.7217 23.925H20.3204L15.5459 17.0959 14.845 16.093 9.26758 8.11499H11.6688L16.1698 14.5535 16.8707 15.556Z" fill="#000" />
      <path d="M26.1906 3H5.80936C4.25783 3 3 4.25783 3 5.80936V26.1906C3 27.7422 4.25783 29 5.80936 29H26.1906C27.7422 29 29 27.7422 29 26.1906V5.80936C29 4.25783 27.7422 3 26.1906 3ZM19.5836 25.0485 14.7521 18.0169 8.70305 25.0485H7.13966L14.0579 17.0069 7.13966 6.93814H12.4164L16.9915 13.5966 22.7195 6.93814H24.2829L17.6859 14.6068 24.8603 25.0485H19.5836Z" fill="#000" />
    </svg>
  );
}

export function MailMark({ size = 22, className }: P) {
  return (
    <svg width={size} height={size} viewBox="0 0 28 28" fill="none" className={className} aria-hidden>
      <circle cx="14" cy="14" r="14" fill="#2196F3" />
      <path d="M13.9967 14.6913 6.61719 11.0097V18.3247C6.6182 18.6955 6.76596 19.0509 7.02819 19.3131 7.29042 19.5754 7.64579 19.7231 8.01664 19.7241H19.9834C20.3542 19.7231 20.7096 19.5754 20.9718 19.3131 21.234 19.0509 21.3818 18.6955 21.3828 18.3247V11.0868L13.9967 14.6913Z" fill="#fff" />
      <path d="M14.0033 13.3088 21.3828 9.70704V9.67532C21.3818 9.30447 21.234 8.9491 20.9718 8.68687 20.7096 8.42464 20.3542 8.27687 19.9834 8.27586H8.01664C7.65432 8.27658 7.30632 8.41741 7.04548 8.66888 6.78464 8.92034 6.63117 9.26296 6.61719 9.625L14.0033 13.3088Z" fill="#fff" />
    </svg>
  );
}

/** stat_share.svg: three joined dots. */
export function ShareMark({ size = 20, className }: P) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className={className} aria-hidden>
      <circle cx="18" cy="5" r="3" /><circle cx="6" cy="12" r="3" /><circle cx="18" cy="19" r="3" />
      <path d="M8.59 13.51 15.42 17.49M15.41 6.51 8.59 10.49" />
    </svg>
  );
}

/** m_food_direction.svg: the paper plane on the Directions pill. */
export function DirectionMark({ size = 16, className }: P) {
  return (
    <svg width={size} height={size} viewBox="0 0 16 16" fill="none" stroke="currentColor" strokeWidth="1.33" strokeLinecap="round" strokeLinejoin="round" className={className} aria-hidden>
      <path d="M2 7.33 14.67 1.33 8.67 14 7.33 8.67 2 7.33Z" />
    </svg>
  );
}

/** A wheelchair user; the icon set has none. */
export function AccessibleMark({ size = 18, className }: P) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round" className={className} aria-hidden>
      <circle cx="10" cy="4" r="1.8" /><path d="M10 8v6h6l2.5 5.5M10 10.5h5" /><path d="M7.2 11.6a5.2 5.2 0 1 0 7.2 6.6" />
    </svg>
  );
}
