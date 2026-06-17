component {

	// Note: my thinking about the request timeout is currently in flux. Previously, I
	// was trying to keep the timeout extra small (and then override as necessary on a
	// per-request basis). But, this added a lot of complexity to a workflow that is
	// inherently unpredictable. Now, I'm going back to using a more flexible request
	// timeout in order to provide more wiggle-room, generally. I'll then monitor the
	// server using something like PMT (Performance Monitoring Tool); and, explicitly
	// address slow-running requests as they emerge.
	cfsetting( requestTimeout = 20 );
	cfsetting( showDebugOutput = false );

	// Define application settings.
	this.name = "CFSummit2026Schedule";
	this.applicationTimeout = createTimeSpan( 1, 0, 0, 0 );
	this.sessionManagement = false;
	this.setClientCookies = false;
	// As a security best practice, we DO NOT WANT to search for unscoped variables in any
	// scope other than the core variables, local, and arguments scope. The CGI, FORM,
	// URL, COOKIE, etc. should only ever be referenced explicitly.
	this.searchImplicitScopes = false;
	// Make sure that every struct key-case matches its original defining context. This
	// way, we don't get any unexpected upper-casing of keys (a legacy CFML behavior).
	this.serialization = {
		preserveCaseForStructKey: true,
		preserveCaseForQueryColumn: true,
	};
	// Make sure that all arrays are passed by reference. Historically, arrays have been
	// passed by value, which has no place in a modern language.
	this.passArrayByReference = true;
	// In addition to CFM/CFML files, only allow HTML files to be compiled and executed
	// as CFML code when transcluded with a cfinclude tag. All other includes will be
	// consumed as static content.
	this.compileExtForInclude = "html";
	// Stop ColdFusion from replacing "<script>" tags with "InvalidTag". This doesn't
	// really help us out.
	this.scriptProtect = "none";
	// Block all file extensions by default. This will require each fileUpload() call to
	// have an explicit set of allow-listed mime-types.
	this.blockedExtForFileUpload = "*";

	// Define the server mappings (for components and expandPath() calls).
	this.wwwRoot = getDirectoryFromPath( getCurrentTemplatePath() );
	this.mappings = [
		"/": this.wwwRoot,
	];

	// ---
	// LIFE-CYCLE METHODS.
	// ---

	/**
	* I handle uncaught errors that bubble up to the application boundary.
	*/
	public void function onError( required any exception ) {

		// CAUTION: this is a development-time only file. Dumping out the exception is
		// safe to do in this context.
		writeDump( exception );
		abort;

	}

}
