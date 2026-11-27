public class CRM_CKYCWrapper {
    
    public String status;
	public String data;
	public Error error;
	public class Error {
		public String errorCode;
		public String errorType;
		public String errorMessage;
	}
    
    public static CRM_CKYCWrapper parse(String json) {
		return (CRM_CKYCWrapper) System.JSON.deserialize(json, CRM_CKYCWrapper.class);
	}

}