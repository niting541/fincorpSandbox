public with sharing class CRM_Email_Translator_Wrapper {
    // Class to represent the ChatGPT response structure
    public class ChatGPTResponse {
        public String id;
        public String objectType;
        public Long created;
        public String model;
        public List<Choice> choices;
        public Usage usage;
        public String service_tier;
        public String system_fingerprint;
    }
    
    public class Choice {
        public Integer index;
        public Message message;
        public Object logprobs;
        public String finish_reason;
    }
    
    public class Message {
        public String role;
        public String content;
        public Object refusal;
        public List<Object> annotations;
    }
    
    public class Usage {
        public Integer prompt_tokens;
        public Integer completion_tokens;
        public Integer total_tokens;
        public PromptTokensDetails prompt_tokens_details;
        public CompletionTokensDetails completion_tokens_details;
    }
    
    public class PromptTokensDetails {
        public Integer cached_tokens;
        public Integer audio_tokens;
    }
    
    public class CompletionTokensDetails {
        public Integer reasoning_tokens;
        public Integer audio_tokens;
        public Integer accepted_prediction_tokens;
        public Integer rejected_prediction_tokens;
    }
}