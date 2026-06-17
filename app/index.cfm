<cfscript>

	e = encodeForHtml;
	e4a = encodeForHtmlAttribute;
	cfSummitData = prepareData();

	include "./index.view.cfm";
	exit;

	// ------------------------------------------------------------------------------- //
	// ------------------------------------------------------------------------------- //

	/**
	* I load data.json (pulled from the Adobe event site) and decorate it with everything
	* the view needs to render without any ceremony.
	*/
	private struct function prepareData() {

		var data = deserializeJson( fileRead( expandPath( "./data.json" ), "utf-8" ) );

		// The data coming from the Adobe event site is not the easiest to consume,
		// especially regarding track and venue (room) assignment. Normalizing the data
		// will make some properties consistent and add new properties specifically for
		// rendering purposes.
		return normalizeData( data );

	}


	/**
	* I build the collection of session entries for use in the details list.
	*/
	private array function deriveDetailItems( required struct data ) {

		var detailEntries = [];

		for ( var dayEntry in data.days ) {

			for ( var sessionEntry in dayEntry.sessions ) {

				if ( sessionEntry.hasDetail ) {

					detailEntries.append( sessionEntry );

				}

			}

		}

		return detailEntries;

	}


	/**
	* I build the grid slots from the day's sessions.
	*/
	private array function deriveSlots(
		required array sessionEntries,
		required array tracks
		) {

		var slots = [];

		for ( var group in groupSessionsByTime( sessionEntries ) ) {

			var slot = {
				time: group.time,
				cells: [],
			};

			// Spanner slot (1 per slot).
			if ( group.items.len() == 1 ) {

				slot.cells.append({
					isSpanner: true,
					colspan: tracks.len(),
					track: "",
					item: group.items.first(),
				});

			// Tracked slot (N-per slot).
			} else {

				for ( var track in tracks ) {

					slot.cells.append({
						isSpanner: false,
						colspan: 1,
						track: track,
						item: group.itemsByTrack[ track ],
					});

				}

			}

			slots.append( slot );

		}

		return slots;

	}


	/**
	* I derive the breakout track columns from the data.
	*/
	private array function deriveTracks( required array days ) {

		var tracks = setNew();

		// We only need to inspect the first day of sessions because the tracks are the
		// same on all days of the conference.
		for ( var agendaItem in days.first().sessions ) {

			if ( agendaItem.hasTrack ) {

				tracks.add( agendaItem.track );

			}

		}

		return tracks
			.toArray()
			.sort( compareNoCase )
		;

	}


	/**
	* I group a day's agenda items into ordered time slots.
	*/
	private array function groupSessionsByTime( required array sessionEntries ) {

		var index = [:];

		for ( var sessionEntry in sessionEntries ) {

			var key = sessionEntry.startTime;

			if ( ! index.keyExists( key ) ) {

				index[ key ] = {
					time: key,
					items: [],
					itemsByTrack: {},
				};

			}

			index[ key ].items.append( sessionEntry );
			index[ key ].itemsByTrack[ sessionEntry.track ] = sessionEntry;

		}

		return index.valueArray();

	}


	/**
	* I normalize the top-level data structure.
	*/
	private struct function normalizeData( required struct data ) {

		// Data I expect to pull from the JSON.
		param name="data.conference" type="string";
		param name="data.venue" type="string";
		param name="data.sourceUrl" type="string";
		param name="data.source" type="string";
		param name="data.days" type="array";
		param name="data.sponsors" type="array";

		for ( var dayEntry in data.days ) {

			normalizeDay( dayEntry );

		}

		for ( var sponsorEntry in data.sponsors ) {

			normalizeSponsor( sponsorEntry );

		}

		data.tracks = deriveTracks( data.days );
		data.detailItems = deriveDetailItems( data );

		for ( var day in data.days ) {

			day.slots = deriveSlots( day.sessions, data.tracks );

		}

		return data;

	}


	/**
	* I normalize the day data.
	*/
	private void function normalizeDay( required struct dayEntry ) {

		// Data I expect to pull from the JSON.
		param name="dayEntry.day" type="numeric";
		param name="dayEntry.date" type="string";
		param name="dayEntry.sessions" type="array";

		for ( var sessionEntry in dayEntry.sessions ) {

			normalizeSession( sessionEntry, dayEntry.day );

		}

	}


	/**
	* I normalize the session data.
	*/
	private void function normalizeSession(
		required struct sessionEntry,
		required numeric dayIndex
		) {

		// Data I expect to pull from the JSON.
		param name="sessionEntry.code" type="string";
		param name="sessionEntry.title" type="string";
		param name="sessionEntry.description" type="string";
		param name="sessionEntry.track" type="string";
		param name="sessionEntry.venue" type="string";
		param name="sessionEntry.date" type="string";
		param name="sessionEntry.startTime" type="string";
		param name="sessionEntry.endTime" type="string";
		// param name="sessionEntry.durationMinutes" type="numeric";
		param name="sessionEntry.timezone" type="string";
		param name="sessionEntry.speakers" type="array";
		param name="sessionEntry.sponsors" type="array";

		sessionEntry.dayIndex = dayIndex;
		sessionEntry.hasDescription = !! sessionEntry.description.len();
		sessionEntry.hasSpeakers = !! sessionEntry.speakers.len();
		// An item is linked to a detail block only if it carries real content (either a
		// description or speakers). Pure filler items (breakfast, break, lunch, party)
		// render as plain text with no link.
		sessionEntry.hasDetail = ( sessionEntry.hasDescription || sessionEntry.hasSpeakers );

		// For reasons that I don't understand, sessions that are mandatory attendance use
		// the building's address as the venue (possibly because they technically span
		// multiple rooms when the walls are removed). In those cases, we want to move the
		// track (which is, for some reason, "General Room") into the venue.
		if ( sessionEntry.venue.findNoCase( "Las Vegas" ) ) {

			sessionEntry.venue = sessionEntry.track;
			sessionEntry.track = "";

		}

		// If a session has no linked detail information, the venue is misleading (for
		// example, the "break" session shouldn't have a venue associated with it). This
		// isn't perfect - it also removes the venue for "Party"; but, I'm OK with that.
		if ( ! sessionEntry.hasDetail ) {

			sessionEntry.venue = "";
			sessionEntry.track = "";

		}

		sessionEntry.hasVenue = !! sessionEntry.venue.len();
		sessionEntry.hasTrack = !! sessionEntry.track.len();
		sessionEntry.descriptionParagraphs = splitParagraphs( sessionEntry.description );
		// Caution: this slug is not unique for "Lunch", which for some reason has the
		// same code on both days, but we never link to lunch so it's not a problem.
		sessionEntry.slugForCell = "session-#sessionEntry.code#";
		sessionEntry.slugForDetail = "session-#sessionEntry.code#-detail";

		for ( var speakerEntry in sessionEntry.speakers ) {

			normalizeSpeaker( speakerEntry );

		}

		sessionEntry.speakerNames = speakerNames( sessionEntry.speakers );

	}


	/**
	* I normalize the speaker data.
	*/
	private void function normalizeSpeaker( required struct speakerEntry ) {

		// Data I expect to pull from the JSON.
		param name="speakerEntry.name" type="string";
		param name="speakerEntry.company" type="string";
		param name="speakerEntry.title" type="string";
		param name="speakerEntry.bio" type="string";

		var parts = [];

		if ( speakerEntry.title.len() ) {

			parts.append( speakerEntry.title );

		}

		if ( speakerEntry.company.len() ) {

			parts.append( speakerEntry.company );

		}

		speakerEntry.roleLine = parts.toList( ", " );
		speakerEntry.hasRole = !! parts.len();
		speakerEntry.hasBio = !! speakerEntry.bio.len();

	}


	/**
	* I normalize the sponsor data.
	*/
	private void function normalizeSponsor( required struct sponsorEntry ) {

		// Data I expect to pull from the JSON.
		param name="sponsorEntry.name" type="string";
		param name="sponsorEntry.level" type="string";
		param name="sponsorEntry.url" type="string";
		param name="sponsorEntry.description" type="string";

		sponsorEntry.hasUrl = !! sponsorEntry.url.len();
		sponsorEntry.hasDescription = !! sponsorEntry.description.len();

	}


	/**
	* I derive the comma-joined speaker names.
	*/
	private string function speakerNames( required array speakers ) {

		var names = setNew();

		for ( var speaker in speakers ) {

			names.add( speaker.name );

		}

		return names.toList( ", " );

	}


	/**
	* I split a cleaned description into non-empty paragraphs (newline separated).
	*/
	private array function splitParagraphs( required string description ) {

		return description
			.listToArray( chr( 13 ) & chr( 10 ) )
			.filter( ( text ) => text.trim().len() )
		;

	}

</cfscript>
