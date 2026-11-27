import { LightningElement, track } from 'lwc';
import getSearchData from '@salesforce/apex/Salesforce_ChatGpt_Integration.getSearchData';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class ChatGPT extends LightningElement {
    @track searchTerm = '';
    @track responseData = '';
    @track promptHtml = ''; // keep exact rich text HTML typed in the input
    @track errorMessage = '';
    @track isLoading = false;
    @track selectedLanguage = 'English';
    
    // Rate limiting variables
    @track lastCallTime = 0;
    @track isRateLimited = false;
    @track rateLimitMessage = '';
    
    // Configuration
    static RATE_LIMIT_MS = 2000; // 2 second minimum between calls
    static MAX_RETRIES = 3;
    static RETRY_DELAY_MS = 1000;
    
    // Language options
    languageOptions = [
        { label: 'Hindi', value: 'Hindi' },
        { label: 'Punjabi', value: 'Punjabi' },
        { label: 'Bengali', value: 'Bengali' },
        { label: 'Marathi', value: 'Marathi' },
        { label: 'Urdu', value: 'Urdu' },
        { label: 'Oriya', value: 'Oriya' },
        { label: 'Assamese', value: 'Assamese' },
        { label: 'Malayalam', value: 'Malayalam' },
        { label: 'Telugu', value: 'Telugu' },
        { label: 'Tamil', value: 'Tamil' },
        { label: 'Gujarati', value: 'Gujarati' },
        { label: 'Kannada', value: 'Kannada' },
        { label: 'Konkani', value: 'Konkani' }
    ];

    get buttonLabel() {
        if (this.isRateLimited) {
            return 'Please wait...';
        }
        return this.isLoading ? 'Thinking...' : 'TransLate';
    }

    get isButtonDisabled() {
        return this.isRateLimited || this.isLoading || !this.searchTerm?.trim();
    }

    handleInputChange(event) {
        // lightning-input-rich-text returns HTML string in event.detail.value
        const html = event.detail?.value ?? event.target?.value ?? '';
        this.searchTerm = html;
        this.promptHtml = html;
        this.errorMessage = '';
        this.responseData = '';
        
        // Reset rate limit if user starts typing again
        if (this.isRateLimited) {
            this.isRateLimited = false;
            this.rateLimitMessage = '';
        }
    }

    handleLanguageChange(event) {
        this.selectedLanguage = event.target.value;
    }

    // Copy the visible text as shown on UI (plain text, no HTML tags)
    handleCopyResponsePlain() {
        try {
            // Get the rendered text from the container that wraps lightning-formatted-rich-text
            const container = this.template.querySelector('[data-response-text]');
            let plain = '';
            if (container) {
                // innerText returns the visually rendered text (respects line breaks)
                plain = container.innerText || '';
            }

            plain = plain?.trim() || '';

            if (!plain) {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Nothing to copy',
                        message: 'There is no response to copy.',
                        variant: 'warning'
                    })
                );
                return;
            }

            const copyText = plain;

            if (navigator && navigator.clipboard && navigator.clipboard.writeText) {
                navigator.clipboard.writeText(copyText)
                    .then(() => {
                        this.dispatchEvent(
                            new ShowToastEvent({
                                title: 'Copied',
                                message: 'Response copied as shown on screen.',
                                variant: 'success'
                            })
                        );
                    })
                    .catch(() => {
                        this.copyViaTextarea(copyText);
                    });
            } else {
                this.copyViaTextarea(copyText);
            }
        } catch (e) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Copy failed',
                    message: 'Unable to copy the response.',
                    variant: 'error'
                })
            );
        }
    }

    // Check if rate limit is active
    isWithinRateLimit() {
        const now = Date.now();
        return (now - this.lastCallTime) >= ChatGPT.RATE_LIMIT_MS;
    }

    // Update rate limit state
    updateRateLimitState() {
        this.lastCallTime = Date.now();
        this.isRateLimited = true;
        this.rateLimitMessage = `Please wait ${Math.ceil(ChatGPT.RATE_LIMIT_MS/1000)} seconds before asking another question.`;
        
        // Auto-reset rate limit after delay
        setTimeout(() => {
            this.isRateLimited = false;
            this.rateLimitMessage = '';
        }, ChatGPT.RATE_LIMIT_MS);
    }

    handleCopyResponse() {
        try {
            const textToCopy = this.responseData ? this.responseData.toString() : '';
            if (!textToCopy) {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Nothing to copy',
                        message: 'There is no response to copy.',
                        variant: 'warning'
                    })
                );
                return;
            }

            // Prefer modern Clipboard API
            if (navigator && navigator.clipboard && navigator.clipboard.writeText) {
                navigator.clipboard.writeText(textToCopy)
                    .then(() => {
                        this.dispatchEvent(
                            new ShowToastEvent({
                                title: 'Copied',
                                message: 'Response copied to clipboard.',
                                variant: 'success'
                            })
                        );
                    })
                    .catch(() => {
                        // Fallback to execCommand
                        this.copyViaTextarea(textToCopy);
                    });
            } else {
                // Fallback
                this.copyViaTextarea(textToCopy);
            }
        } catch (e) {
            // Final fallback toast
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Copy failed',
                    message: 'Unable to copy the response.',
                    variant: 'error'
                })
            );
        }
    }

    copyViaTextarea(text) {
        const ta = document.createElement('textarea');
        ta.value = text;
        ta.setAttribute('readonly', '');
        ta.style.position = 'absolute';
        ta.style.left = '-9999px';
        document.body.appendChild(ta);
        ta.select();
        try {
            document.execCommand('copy');
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Copied',
                    message: 'Response copied to clipboard.',
                    variant: 'success'
                })
            );
        } catch (err) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Copy failed',
                    message: 'Unable to copy the response.',
                    variant: 'error'
                })
            );
        } finally {
            document.body.removeChild(ta);
        }
    }

    async handleAsk() {
        // Check rate limiting
        if (!this.isWithinRateLimit()) {
            this.updateRateLimitState();
            return;
        }

        this.errorMessage = '';
        this.responseData = '';
        this.isLoading = true;

        try {
            // Use the actual user input as the prompt
            var prompt = this.searchTerm;
            const result = await getSearchData({
                prompt: prompt,
                maxTokens: 512,
                modelName: 'gpt-3.5-turbo',
                language: this.selectedLanguage
            });
            
            // Show translated output. If backend returned plain text with newlines,
            // convert them to <br/> so formatting renders line-by-line in the response box.
            let output = result || '';
            const looksLikeHtml = /<\/?[a-z][\s\S]*>/i.test(output);
            if (!looksLikeHtml) {
                // Escape basic HTML special chars, then convert line breaks to <br/>
                output = output
                    .replace(/&/g, '&')
                    .replace(/</g, '<')
                    .replace(/>/g, '>')
                    .replace(/\r\n|\r|\n/g, '<br/>');
            }
            this.responseData = output;
            // Update rate limiting after successful call
            this.updateRateLimitState();
            
        } catch (error) {
            console.error('ChatGPT error:', error);
            this.errorMessage = 'Failed to get response. Please try again.';
            
            // Even on error, update last call time to prevent spamming
            this.lastCallTime = Date.now();
            this.isLoading = false;
        } finally {
            this.isLoading = false;
        }
    }
}