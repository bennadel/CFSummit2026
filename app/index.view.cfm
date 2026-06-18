<cfoutput>

	<!DOCTYPE html>
	<html lang="en">
	<head>
		<meta charset="utf-8">
		<meta name="viewport" content="width=device-width, initial-scale=1">
		<title>
			Adobe ColdFusion Summit 2026 Schedule
		</title>
		<link rel="shortcut icon" type="image/png" href="https://bennadel-cdn.com/favicon.png"></link>
		<style type="text/css">
			<cfinclude template="./index.view.css" />
		</style>
	</head>
	<body>

		<header class="page-head" id="top">
			<h1>
				#e( cfSummitData.conference )#
			</h1>
			<p class="page-head__venue">
				#e( cfSummitData.venue )#
			</p>
			<p class="page-head__attribution">
				<strong><mark>LEGAL NOTICE:</mark></strong> This is an unofficial, personal reference. None of this content is mine. All schedule, speaker, and sponsor information was sourced from the official agenda at <a href="#e4a( cfSummitData.sourceUrl )#" target="_blank">#e( cfSummitData.sourceUrl )#</a> and reformatted here purely to make it easier for me (<a href="https://www.bennadel.com/" target="_blank">Ben Nadel</a>) to consume during the conference.
			</p>
		</header>

		<!---
			SECTION 1: Per-day schedule grids.
		--->

		<section class="schedule">
			<cfloop array="#cfSummitData.days#" index="day">

				<h2 class="schedule__day">
					Day #e( day.day )# &mdash; #e( day.date )#
				</h2>

				<table class="schedule-table">
				<thead>
					<tr>
						<th class="col-time" scope="col">
							Time
						</th>
						<cfloop array="#cfSummitData.tracks#" index="track">
							<th class="col-track" scope="col">
								#e( track )#
							</th>
						</cfloop>
					</tr>
				</thead>
				<tbody>
					<cfloop array="#day.slots#" index="slot">
						<tr>
							<th class="cell-time" scope="row">
								#e( slot.time )#
							</th>
							<cfloop array="#slot.cells#" index="cell">

								<td class="cell-session" id="#e4a( cell.item.slugForCell )#" colspan="#e4a( cell.colspan )#" data-track="#e4a( cell.track )#">

									<cfif cell.item.hasDetail>
										<a class="session-title" href="###e4a( cell.item.slugForDetail )#">
											#e( cell.item.title )#
										</a>
									<cfelse>
										<span class="session-title session-title--plain">
											#e( cell.item.title )#
										</span>
									</cfif>

									<cfif cell.item.hasSpeakers>
										<span class="cell-speakers">
											#e( cell.item.speakerNames )#
										</span>
									</cfif>
									<cfif cell.item.hasVenue>
										<span class="cell-venue">
											#e( cell.item.venue )#
										</span>
									</cfif>
								</td>

							</cfloop>
						</tr>
					</cfloop>
				</tbody>
				</table>

			</cfloop>
		</section>

		<!---
			SECTION 2: Session descriptions, linearly, in grid order. Only sessions
			with real content (a description or speakers) appear here.
		--->
		<section class="details">

			<h2 class="details__heading">
				Session Details
			</h2>

			<cfloop array="#cfSummitData.detailItems#" index="agendaItem">

				<article class="session-detail" id="#e4a( agendaItem.slugForDetail )#">

					<h3 class="session-detail__title">
						#e( agendaItem.title )#
					</h3>

					<p class="session-detail__meta">
						<span>Day #e( agendaItem.dayIndex )#, #e( agendaItem.date )#</span>
						<span>#e( agendaItem.startTime )#&ndash;#e( agendaItem.endTime )# #e( agendaItem.timezone )#</span>
						<cfif agendaItem.hasVenue>
							<span>#e( agendaItem.venue )#</span>
						</cfif>
					</p>

					<cfif agendaItem.hasSpeakers>
						<ul class="speakers">
							<cfloop array="#agendaItem.speakers#" index="sp">

								<li class="speaker">
									<span class="speaker__name">#e( sp.name )#</span>
									<cfif sp.hasRole>
										<span class="speaker__role">#e( sp.roleLine )#</span>
									</cfif>
									<cfif sp.hasBio>
										<span class="speaker__bio">
											#e( sp.bio )#
										</span>
									</cfif>
								</li>

							</cfloop>
						</ul>
					</cfif>

					<cfif agendaItem.hasDescription>

						<div class="session-detail__description">
							<cfloop array="#agendaItem.descriptionParagraphs#" index="para">

								<p>
									#e( para )#
								</p>

							</cfloop>
						</div>

					</cfif>

					<p class="session-detail__back">
						<a href="###e4a( agendaItem.slugForCell )#">&uarr; Back to schedule</a>
					</p>
				</article>

			</cfloop>

		</section>

		<!--- SECTION 3: Sponsors (already sorted by level then name in data.json). --->
		<section class="sponsors">

			<h2 class="sponsors__heading">
				Sponsors
			</h2>

			<ul class="sponsor-list">
				<cfloop array="#cfSummitData.sponsors#" index="sponsor">

					<li class="sponsor">
						<cfif sponsor.hasUrl>
							<a class="sponsor__name" href="#e4a( sponsor.url )#">#e( sponsor.name )#</a>
						<cfelse>
							<span class="sponsor__name">#e( sponsor.name )#</span>
						</cfif>

						<span class="sponsor__level">- #e( sponsor.level )#</span>

						<cfif sponsor.hasDescription>
							<span class="sponsor__description">
								#e( sponsor.description )#
							</span>
						</cfif>
					</li>

				</cfloop>
			</ul>

		</section>

	</body>
	</html>

</cfoutput>
