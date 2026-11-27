({
	doInit : function(component, event, helper) {
        var pageRef = component.get("v.pageReference");
        var myValue = pageRef.state.uid;
        component.set("v.myValue",myValue);
	    console.log('#myValue '+ component.get("v.myValue"));    
         // Call back method
        var action = component.get("c.SearchCustomerByPhone");
        action.setParams({ TelephoneNumber : component.get("v.myValue") });
        action.setCallback(this, function(response) {            
            var responseValue = response.getReturnValue(); 
            component.set("v.accounts",responseValue);
            
        });
        
        // Enqueue Action
        $A.enqueueAction(action);
	}
})