({ 
    doInit : function(component, event, helper) { 
    }
    ,
    onRender: function(cmp, event, helper) {
       
        var recordId = cmp.get("v.recordId");
        cmp.find('crm_Email_TranslationViaGoogle').translate(recordId);  // calling lwc google translate component.
    } 
    
})