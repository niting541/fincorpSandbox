public without sharing class CRM_DigitalNOC {

    private static final String FRONT_SUFFIX = ':FRONT';
    private static final String BACK_SUFFIX = ':BACK';

    @AuraEnabled
    public static Map<String, Object> getPageState(String recordId) {

        Map<String, Object> response = new Map<String, Object>{
            'canSubmit' => false,
            'alreadySubmitted' => false,
            'expired' => false,
            'message' => ''
        };

        if (String.isBlank(recordId)) {
            response.put('message', 'Invalid Case link.');
            return response;
        }

        try {
            Case c = [
                SELECT Id, Status, CRM_NOC_Details_Submitted__c
                FROM Case
                WHERE Id = :recordId
                LIMIT 1
            ];

            if (c.CRM_NOC_Details_Submitted__c == true) {
                response.put('alreadySubmitted', true);
                response.put('message', 'Details already submitted.');
                return response;
            }

            // Reuse the existing public-link validation.
            Map<String, Object> accessResult =
                CRM_PasswordProtection.evaluateCaseAccess(recordId);

            Boolean expired =
                (Boolean) accessResult.get(CRM_Constants.VAR_ISLINKEXPIRED);

            Boolean legacySubmitted =
                (Boolean) accessResult.get(CRM_Constants.VAR_DOCALREADYSUBMITTED);

            Boolean showNoc =
                (Boolean) accessResult.get(
                    CRM_GenerateDoc_Constants.VAR_ShowNOCSection
                );

            if (expired == true) {
                response.put('expired', true);
                response.put('message', 'This link has expired.');
                return response;
            }

            if (legacySubmitted == true) {
                response.put('alreadySubmitted', true);
                response.put('message', 'Details already submitted.');
                return response;
            }

            if (showNoc == true) {
                response.put('canSubmit', true);
                response.put('message', 'Please submit your vehicle details.');
            } else {
                response.put(
                    'message',
                    'This link is not currently available for submission.'
                );
            }

        } catch (Exception e) {

    System.debug(LoggingLevel.ERROR,
        'Digital NOC Validation Error: ' + e.getMessage());

    System.debug(LoggingLevel.ERROR,
        'Error Line Number: ' + e.getLineNumber());

    System.debug(LoggingLevel.ERROR,
        'Stack Trace: ' + e.getStackTraceString());

    response.put(
        'message',
        'ERROR: ' + e.getMessage() +
        ' | Line: ' + e.getLineNumber()
    );
}

        return response;
    }


    @AuraEnabled
    public static String submitVehicleDetails(
        String recordId,
        String vehicleRegistrationNo,
        String chassisNo,
        String engineNo
    ) {

        if (String.isBlank(recordId)) {
            throw new AuraHandledException('Invalid Case link.');
        }

        if (String.isBlank(vehicleRegistrationNo) ||
            String.isBlank(chassisNo) ||
            String.isBlank(engineNo)) {
            throw new AuraHandledException('Please enter all vehicle details.');
        }

        try {
            // Lock the Case to prevent simultaneous submissions.
            Case caseRecord = [
                SELECT Id, Status, CRM_NOC_Details_Submitted__c
                FROM Case
                WHERE Id = :recordId
                LIMIT 1
                FOR UPDATE
            ];

            if (caseRecord.CRM_NOC_Details_Submitted__c == true) {
                return 'ALREADY_SUBMITTED';
            }

            // Revalidate the link at submission time.
            Map<String, Object> accessResult =
                CRM_PasswordProtection.evaluateCaseAccess(recordId);

            Boolean expired =
                (Boolean) accessResult.get(CRM_Constants.VAR_ISLINKEXPIRED);

            Boolean legacySubmitted =
                (Boolean) accessResult.get(CRM_Constants.VAR_DOCALREADYSUBMITTED);

            Boolean showNoc =
                (Boolean) accessResult.get(
                    CRM_GenerateDoc_Constants.VAR_ShowNOCSection
                );

            if (expired == true) {
                throw new AuraHandledException('This link has expired.');
            }

            if (legacySubmitted == true || showNoc != true) {
                throw new AuraHandledException(
                    'This link is no longer available for submission.'
                );
            }

            String frontToken = recordId + FRONT_SUFFIX;
            String backToken = recordId + BACK_SUFFIX;

            Set<String> uploadTokens = new Set<String>{
                frontToken,
                backToken
            };

            // Guest upload does not return documentId.
            // Retrieve the ContentVersion records using the custom field.
            List<ContentVersion> uploadedFiles = [
                SELECT Id, ContentDocumentId,
                       CRM_NOC_Guest_fileupload__c,
                       CreatedDate
                FROM ContentVersion
                WHERE CRM_NOC_Guest_fileupload__c IN :uploadTokens
                AND IsLatest = true
                ORDER BY CreatedDate DESC
            ];

            Map<String, ContentVersion> fileByToken =
                new Map<String, ContentVersion>();

            for (ContentVersion cv : uploadedFiles) {
                if (!fileByToken.containsKey(
                    cv.CRM_NOC_Guest_fileupload__c
                )) {
                    fileByToken.put(
                        cv.CRM_NOC_Guest_fileupload__c,
                        cv
                    );
                }
            }

            if (!fileByToken.containsKey(frontToken)) {
                throw new AuraHandledException(
                    'Please upload the front side of the RC copy.'
                );
            }

            if (!fileByToken.containsKey(backToken)) {
                throw new AuraHandledException(
                    'Please upload the back side of the RC copy.'
                );
            }

            Set<Id> documentIds = new Set<Id>{
                fileByToken.get(frontToken).ContentDocumentId,
                fileByToken.get(backToken).ContentDocumentId
            };

            if (documentIds.contains(null)) {
                throw new AuraHandledException(
                    'Unable to process the uploaded RC files. Please upload again.'
                );
            }

            // Avoid creating duplicate links.
            Set<Id> alreadyLinked = new Set<Id>();

            for (ContentDocumentLink existingLink : [
                SELECT ContentDocumentId
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :recordId
                AND ContentDocumentId IN :documentIds
            ]) {
                alreadyLinked.add(existingLink.ContentDocumentId);
            }

            List<ContentDocumentLink> linksToInsert =
                new List<ContentDocumentLink>();

            for (Id documentId : documentIds) {
                if (!alreadyLinked.contains(documentId)) {
                    linksToInsert.add(new ContentDocumentLink(
                        LinkedEntityId = recordId,
                        ContentDocumentId = documentId,
                        ShareType = 'V',
                        Visibility = 'InternalUsers'
                    ));
                }
            }

            if (!linksToInsert.isEmpty()) {
                insert linksToInsert;
            }

            // Update only the required Case fields.
            caseRecord.CRM_Vehicle_Registration_No__c =
                vehicleRegistrationNo.trim();

            caseRecord.CRM_Chassis_No__c = chassisNo.trim();
            caseRecord.CRM_Engine_No__c = engineNo.trim();
            caseRecord.CRM_NOC_Details_Submitted__c = true;
            caseRecord.Status = 'Working';
            caseRecord.CRM_Case_Action__c = CRM_GenerateDoc_Constants.VAR_PDDTASK;
           

            update caseRecord;

            return 'SUCCESS';

        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            System.debug(
                'Digital NOC submission error: ' +
                e.getMessage() + ' at line ' + e.getLineNumber()
            );

            throw new AuraHandledException(
                'Unable to submit the details. Please try again or contact Customer Care.'
            );
        }
    }
}