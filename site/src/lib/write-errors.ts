/** Why the database refused a comment or a review written without an account
 *  (00097), in words for the writer. */
export function refusal(message: string, t: (he: string, en: string) => string): string {
  if (message.includes('name-length')) return t('כתבו שם באורך 2 עד 60 תווים', 'Enter a name of 2 to 60 characters');
  if (message.includes('text-length')) return t('הטקסט קצר או ארוך מדי', 'The text is too short or too long');
  if (message.includes('too-many')) return t('נשלחו יותר מדי הודעות מהרשת הזו. נסו שוב בעוד שעה', 'Too many were sent from this network. Try again in an hour');
  return t('השליחה לא הצליחה. נסו שוב', 'It was not sent. Try again');
}
