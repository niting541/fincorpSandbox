global without sharing class CTI_Daily_Agent_PerformanceBatch
    implements Database.Batchable<SObject>, Schedulable {

    private static final Integer DEFAULT_BATCH_SIZE = 100;
    private Date startDate;
    private Date endDate;
    private Set<Id> agentIds;

    private class BatchDataException extends Exception {}

    private class DailyTotals {
        Id agentId;
        Date reportDate;
        String agentName;
        Boolean hasOnlineStatus = false;
        Boolean hasOncallStatus = false;
        Integer onlineSeconds = 0;
        Integer oncallSeconds = 0;
        Integer notReadySeconds = 0;
        Integer busySeconds = 0;
        Integer wrapSeconds = 0;
        Integer lunchSeconds = 0;
        Integer optionalBreakSeconds = 0;
        Integer coachingSeconds = 0;
        Integer outboundAuxSeconds = 0;
        Integer teaBreakSeconds = 0;
        Integer offlineOutCount = 0;
        Integer inboundCalls = 0;
        Integer inboundAnswered = 0;
        Integer outboundCalls = 0;
        Integer outboundAnswered = 0;
        Integer inboundTalkSeconds = 0;
        Integer inboundHoldSeconds = 0;
        Integer inboundWrapSeconds = 0;
        Integer outboundTalkSeconds = 0;
        Integer outboundHoldSeconds = 0;
        Datetime firstLogin;
        Datetime offlineLogout;
        Datetime onlineLogout;
    }

    global CTI_Daily_Agent_PerformanceBatch() {
        this(Date.today().addDays(-1), Date.today().addDays(-1), null);
    }

    global CTI_Daily_Agent_PerformanceBatch(Date reportDate) {
        this(reportDate, reportDate, null);
    }

    global CTI_Daily_Agent_PerformanceBatch(Date startDate, Date endDate) {
        this(startDate, endDate, null);
    }

    global CTI_Daily_Agent_PerformanceBatch(
        Date startDate,
        Date endDate,
        Set<Id> agentIds
    ) {
        if (startDate == null || endDate == null || startDate > endDate) {
            throw new BatchDataException('Provide a valid inclusive date range.');
        }
        this.startDate = startDate;
        this.endDate = endDate;
        this.agentIds = agentIds == null ? null : new Set<Id>(agentIds);
    }

    global Database.QueryLocator start(Database.BatchableContext context) {
        Datetime rangeStart = Datetime.newInstance(startDate, Time.newInstance(0, 0, 0, 0));
        Datetime rangeEnd = Datetime.newInstance(endDate.addDays(1), Time.newInstance(0, 0, 0, 0));
        if (agentIds == null) {
            return Database.getQueryLocator([
                SELECT Id, Name
                FROM User
                WHERE Id IN (
                    SELECT tdc_360CTI__User__c
                    FROM tdc_360CTI__User_Status__c
                    WHERE CreatedDate >= :rangeStart
                        AND CreatedDate < :rangeEnd
                )
            ]);
        }
        return Database.getQueryLocator([
            SELECT Id, Name
            FROM User
            WHERE Id IN :agentIds
                AND Id IN (
                    SELECT tdc_360CTI__User__c
                    FROM tdc_360CTI__User_Status__c
                    WHERE CreatedDate >= :rangeStart
                        AND CreatedDate < :rangeEnd
                )
        ]);
    }

    global void execute(Database.BatchableContext context, List<SObject> scope) {
        if (scope.isEmpty()) {
            return;
        }

        List<User> agents = new List<User>();
        Set<Id> scopedAgentIds = new Set<Id>();
        Map<Id, String> agentNames = new Map<Id, String>();
        for (SObject record : scope) {
            User agent = (User)record;
            agents.add(agent);
            scopedAgentIds.add(agent.Id);
            agentNames.put(agent.Id, agent.Name);
        }

        Datetime rangeStart = Datetime.newInstance(startDate, Time.newInstance(0, 0, 0, 0));
        Datetime rangeEnd = Datetime.newInstance(endDate.addDays(1), Time.newInstance(0, 0, 0, 0));
        Map<String, DailyTotals> totalsByKey = new Map<String, DailyTotals>();

        List<tdc_360CTI__User_Status__c> statuses = [
            SELECT Id, Name, CreatedDate, tdc_360CTI__User__c,
                tdc_360CTI__In_Time__c, tdc_360CTI__Out_Time__c,
                tdc_360CTI__Total_Duration_In_minutes__c,
                tdc_360CTI__Duration_Track__c, first_Login_In__c
            FROM tdc_360CTI__User_Status__c
            WHERE tdc_360CTI__User__c IN :scopedAgentIds
                AND CreatedDate >= :rangeStart
                AND CreatedDate < :rangeEnd
        ];

        for (tdc_360CTI__User_Status__c statusRecord : statuses) {
            Date reportDate = statusRecord.CreatedDate.date();
            DailyTotals totals = getTotals(
                totalsByKey,
                statusRecord.tdc_360CTI__User__c,
                reportDate,
                agentNames
            );
            aggregateStatus(totals, statusRecord, reportDate);
        }

        List<tdc_360CTI__Call_Log__c> ownedCallLogs = [
            SELECT Id, OwnerId, CreatedDate, tdc_360CTI__Call_Type__c,
                tdc_360CTI__Answered_Seconds__c, tdc_360CTI__Call_Hold_Time__c,
                tdc_360CTI__Call_Duration__c
            FROM tdc_360CTI__Call_Log__c
            WHERE OwnerId IN :scopedAgentIds
                AND CreatedDate >= :rangeStart
                AND CreatedDate < :rangeEnd
        ];

        for (tdc_360CTI__Call_Log__c callLog : ownedCallLogs) {
            aggregateCallLog(
                getTotals(totalsByKey, callLog.OwnerId, callLog.CreatedDate.date(), agentNames),
                callLog
            );
        }

        List<tdc_360CTI__Call_Log__c> missedCallLogs = [
            SELECT Id, CreatedDate, tdc_360CTI__Call_Missed_by_Users__c
            FROM tdc_360CTI__Call_Log__c
            WHERE tdc_360CTI__Call_Type__c = 'Missed Call'
                AND CreatedDate >= :rangeStart
                AND CreatedDate < :rangeEnd
        ];

        for (tdc_360CTI__Call_Log__c missedCall : missedCallLogs) {
            String missedUsers = missedCall.tdc_360CTI__Call_Missed_by_Users__c;
            if (String.isBlank(missedUsers)) {
                continue;
            }
            for (User agent : agents) {
                if (String.isNotBlank(agent.Name) &&
                    missedUsers.toLowerCase().contains(agent.Name.toLowerCase())) {
                    DailyTotals totals = getTotals(
                        totalsByKey,
                        agent.Id,
                        missedCall.CreatedDate.date(),
                        agentNames
                    );
                    totals.inboundCalls++;
                }
            }
        }

        writeReportRows(totalsByKey, scopedAgentIds);
    }

    global void finish(Database.BatchableContext context) {
    }

    global void execute(SchedulableContext context) {
        Database.executeBatch(new CTI_Daily_Agent_PerformanceBatch(), DEFAULT_BATCH_SIZE);
    }

    private static DailyTotals getTotals(
        Map<String, DailyTotals> totalsByKey,
        Id agentId,
        Date reportDate,
        Map<Id, String> agentNames
    ) {
        String key = buildKey(agentId, reportDate);
        if (!totalsByKey.containsKey(key)) {
            DailyTotals totals = new DailyTotals();
            totals.agentId = agentId;
            totals.reportDate = reportDate;
            totals.agentName = agentNames.get(agentId);
            totalsByKey.put(key, totals);
        }
        return totalsByKey.get(key);
    }

    private static void aggregateStatus(
        DailyTotals totals,
        tdc_360CTI__User_Status__c statusRecord,
        Date reportDate
    ) {
        String statusName = statusRecord.Name == null ? '' : statusRecord.Name.trim();

        if (statusName.equalsIgnoreCase('Online')) {
            totals.hasOnlineStatus = true;
            totals.onlineSeconds += statusDurationSeconds(statusRecord);
            Datetime firstInTime = parseFirstLoginFromTrack(
                statusRecord.tdc_360CTI__Duration_Track__c,
                reportDate
            );
            if (firstInTime == null &&
                statusRecord.first_Login_In__c != null &&
                statusRecord.first_Login_In__c.date() == reportDate) {
                firstInTime = statusRecord.first_Login_In__c;
            }
            if (firstInTime != null) {
                keepEarliest(totals, firstInTime);
            }
            Datetime lastOutTime = parseLastLogoutFromTrack(
                statusRecord.tdc_360CTI__Duration_Track__c,
                reportDate
            );
            if (lastOutTime != null) {
                keepLatestOnlineLogout(totals, lastOutTime);
            } else if (statusRecord.tdc_360CTI__Out_Time__c != null &&
                statusRecord.tdc_360CTI__Out_Time__c.date() == reportDate) {
                keepLatestOnlineLogout(totals, statusRecord.tdc_360CTI__Out_Time__c);
            }
        } else if (statusName.equalsIgnoreCase('Oncall')) {
            totals.hasOncallStatus = true;
            totals.oncallSeconds += statusDurationSeconds(statusRecord);
        } else if (statusName.toLowerCase().startsWith('away_')) {
            Integer seconds = statusDurationSeconds(statusRecord);
            totals.notReadySeconds += seconds;
            String awayType = statusName.substring(5).trim().toLowerCase();
            if (awayType == 'lunch break') {
                totals.lunchSeconds += seconds;
            } else if (awayType == 'optional break') {
                totals.optionalBreakSeconds += seconds;
            } else if (awayType == 'coaching') {
                totals.coachingSeconds += seconds;
            } else if (awayType == 'outbound aux') {
                totals.outboundAuxSeconds += seconds;
            } else if (awayType == 'tea break') {
                totals.teaBreakSeconds += seconds;
            }
        } else if (statusName.toLowerCase().startsWith('offline_')) {
            totals.offlineOutCount += countOutEntries(statusRecord.tdc_360CTI__Duration_Track__c);
            if (statusRecord.tdc_360CTI__In_Time__c != null &&
                statusRecord.tdc_360CTI__In_Time__c.date() == reportDate) {
                keepLatestOfflineLogout(totals, statusRecord.tdc_360CTI__In_Time__c);
            }
        }
    }

    private static void aggregateCallLog(
        DailyTotals totals,
        tdc_360CTI__Call_Log__c callLog
    ) {
        String callType = callLog.tdc_360CTI__Call_Type__c == null
            ? ''
            : callLog.tdc_360CTI__Call_Type__c.trim();
        Boolean isInbound = callType.equalsIgnoreCase('Incoming');
        Boolean isOutbound = callType.equalsIgnoreCase('Outgoing');
        if (!isInbound && !isOutbound) {
            return;
        }

        Integer answeredSeconds = callLog.tdc_360CTI__Answered_Seconds__c == null
            ? 0
            : callLog.tdc_360CTI__Answered_Seconds__c.intValue();

        if (isInbound) {
            if (answeredSeconds > 0) {
                Integer holdSeconds = parseDurationSeconds(
                    callLog.tdc_360CTI__Call_Hold_Time__c,
                    'tdc_360CTI__Call_Hold_Time__c',
                    callLog.Id
                );
                Integer callDurationSeconds = parseDurationSeconds(
                    callLog.tdc_360CTI__Call_Duration__c,
                    'tdc_360CTI__Call_Duration__c',
                    callLog.Id
                );
                totals.inboundCalls++;
                totals.inboundAnswered++;
                totals.busySeconds += answeredSeconds;
                totals.inboundTalkSeconds += answeredSeconds;
                totals.inboundHoldSeconds += holdSeconds;
                totals.inboundWrapSeconds += callDurationSeconds;
                totals.wrapSeconds += callDurationSeconds;
            }
        } else {
            totals.outboundCalls++;
            if (answeredSeconds > 0) {
                Integer holdSeconds = parseDurationSeconds(
                    callLog.tdc_360CTI__Call_Hold_Time__c,
                    'tdc_360CTI__Call_Hold_Time__c',
                    callLog.Id
                );
                Integer callDurationSeconds = parseDurationSeconds(
                    callLog.tdc_360CTI__Call_Duration__c,
                    'tdc_360CTI__Call_Duration__c',
                    callLog.Id
                );
                totals.outboundAnswered++;
                totals.busySeconds += answeredSeconds;
                totals.outboundTalkSeconds += answeredSeconds;
                totals.outboundHoldSeconds += holdSeconds;
                totals.wrapSeconds += callDurationSeconds;
            }
        }
    }

    private void writeReportRows(
        Map<String, DailyTotals> totalsByKey,
        Set<Id> scopedAgentIds
    ) {
        if (totalsByKey.isEmpty()) {
            return;
        }

        Map<String, CTI_Daily_Agent_Performance__c> existingByKey =
            new Map<String, CTI_Daily_Agent_Performance__c>();
        for (CTI_Daily_Agent_Performance__c reportRow : [
            SELECT Id, Agent_Name__c, Date__c
            FROM CTI_Daily_Agent_Performance__c
            WHERE Agent_Name__c IN :scopedAgentIds
                AND Date__c >= :startDate
                AND Date__c <= :endDate
        ]) {
            String key = buildKey(reportRow.Agent_Name__c, reportRow.Date__c);
            if (existingByKey.containsKey(key)) {
                throw new BatchDataException(
                    'Multiple CTI Daily Agent Performance rows exist for the same agent and date.'
                );
            }
            existingByKey.put(key, reportRow);
        }

        List<CTI_Daily_Agent_Performance__c> rowsToUpsert =
            new List<CTI_Daily_Agent_Performance__c>();
        for (String key : totalsByKey.keySet()) {
            DailyTotals totals = totalsByKey.get(key);
            CTI_Daily_Agent_Performance__c reportRow = existingByKey.get(key);
            if (reportRow == null) {
                reportRow = new CTI_Daily_Agent_Performance__c();
                reportRow.Name = buildReportName(totals.agentName, totals.reportDate);
            }
            populateReportRow(reportRow, totals);
            rowsToUpsert.add(reportRow);
        }
        upsert rowsToUpsert;
    }

    private static void populateReportRow(
        CTI_Daily_Agent_Performance__c reportRow,
        DailyTotals totals
    ) {
        Integer otherSeconds =
            totals.notReadySeconds +
            totals.busySeconds +
            totals.wrapSeconds;
        Integer activeSeconds;
        Integer readySeconds;

        if (totals.hasOnlineStatus) {
            activeSeconds = totals.onlineSeconds;
            readySeconds = activeSeconds > otherSeconds
                ? activeSeconds - otherSeconds
                : 0;
        } else if (totals.hasOncallStatus) {
            readySeconds = totals.oncallSeconds;
            activeSeconds = readySeconds + otherSeconds;
        } else {
            readySeconds = 0;
            activeSeconds = otherSeconds;
        }

        Datetime logoutTime = totals.offlineLogout == null
            ? totals.onlineLogout
            : totals.offlineLogout;

        reportRow.Agent_Name__c = totals.agentId;
        reportRow.Date__c = totals.reportDate;
        reportRow.Logged_In_Time__c = toTime(totals.firstLogin);
        reportRow.Log_out_Time__c = toTime(logoutTime);
        reportRow.Total_Voice_Logins__c = totals.hasOnlineStatus
            ? 1 + totals.offlineOutCount
            : 0;
        reportRow.Active_Time__c = formatDurationSeconds(activeSeconds);
        reportRow.Ready_Time__c = formatDurationSeconds(readySeconds);
        reportRow.Not_Ready_Time__c = formatDurationSeconds(totals.notReadySeconds);
        reportRow.Busy_Time__c = formatDurationSeconds(totals.busySeconds);
        reportRow.Wrap_Time__c = formatDurationSeconds(totals.wrapSeconds);
        reportRow.IB_Calls__c = totals.inboundCalls;
        reportRow.IB_Answered__c = totals.inboundAnswered;
        reportRow.OB_Calls__c = totals.outboundCalls;
        reportRow.OB_Answered__c = totals.outboundAnswered;
        reportRow.IB_Talk_Time__c = formatDurationSeconds(totals.inboundTalkSeconds);
        reportRow.IB_Hold_Time__c = formatDurationSeconds(totals.inboundHoldSeconds);
        reportRow.IB_Wrap_Time__c = formatDurationSeconds(totals.inboundWrapSeconds);
        reportRow.OB_Talk_Time__c = formatDurationSeconds(totals.outboundTalkSeconds);
        reportRow.OB_Hold_Time__c = formatDurationSeconds(totals.outboundHoldSeconds);
        reportRow.Lunch_Break__c = formatDurationSeconds(totals.lunchSeconds);
        reportRow.Optional_Break__c = formatDurationSeconds(totals.optionalBreakSeconds);
        reportRow.Coaching__c = formatDurationSeconds(totals.coachingSeconds);
        reportRow.Outbound_Aux__c = formatDurationSeconds(totals.outboundAuxSeconds);
        reportRow.Tea_Break__c = formatDurationSeconds(totals.teaBreakSeconds);
        reportRow.Total_Login_Time__c = formatDurationSeconds(
            loginDurationSeconds(totals.firstLogin, logoutTime)
        );
    }

    private static Integer loginDurationSeconds(Datetime loginTime, Datetime logoutTime) {
        if (loginTime == null || logoutTime == null || logoutTime < loginTime) {
            return 0;
        }
        return Integer.valueOf(String.valueOf((logoutTime.getTime() - loginTime.getTime()) / 1000));
    }

    @TestVisible
    private static Integer statusDurationSeconds(
        tdc_360CTI__User_Status__c statusRecord
    ) {
        Datetime inTime = statusRecord.tdc_360CTI__In_Time__c;
        Datetime outTime = statusRecord.tdc_360CTI__Out_Time__c;
        if (inTime != null && outTime != null && outTime >= inTime) {
            return Integer.valueOf(String.valueOf((outTime.getTime() - inTime.getTime()) / 1000));
        }
        return minutesToSeconds(statusRecord.tdc_360CTI__Total_Duration_In_minutes__c);
    }

    private static Integer minutesToSeconds(Decimal minutes) {
        return minutes == null
            ? 0
            : (minutes * 60)
                .setScale(0, RoundingMode.HALF_UP)
                .intValue();
    }

    @TestVisible
    private static Datetime parseFirstLoginFromTrack(String durationTrack, Date reportDate) {
        return parseTrackTime(durationTrack, reportDate, 'IN', false);
    }

    @TestVisible
    private static Datetime parseLastLogoutFromTrack(String durationTrack, Date reportDate) {
        return parseTrackTime(durationTrack, reportDate, 'OUT', true);
    }

    private static Datetime parseTrackTime(
        String durationTrack,
        Date reportDate,
        String direction,
        Boolean lastOccurrence
    ) {
        if (String.isBlank(durationTrack) || reportDate == null) {
            return null;
        }

        Matcher matcher = Pattern.compile(
            '(?i)\\b' + direction +
            '\\s+TIME\\b[\\s\\S]{0,64}?\\b(\\d{1,2}:\\d{2}(?::\\d{2})?)\\s*(AM|PM)?'
        ).matcher(durationTrack);

        Datetime selectedTime;
        while (matcher.find()) {
            List<String> timeParts = matcher.group(1).split(':');
            Integer hour = Integer.valueOf(timeParts[0]);
            Integer minute = Integer.valueOf(timeParts[1]);
            Integer second = timeParts.size() == 3 ? Integer.valueOf(timeParts[2]) : 0;
            String meridiem = matcher.group(2);
            if (meridiem != null) {
                if (hour < 1 || hour > 12) {
                    throw new BatchDataException(
                        'Invalid ' + direction + ' TIME value in Duration Track.'
                    );
                }
                if (meridiem.equalsIgnoreCase('PM') && hour < 12) {
                    hour += 12;
                } else if (meridiem.equalsIgnoreCase('AM') && hour == 12) {
                    hour = 0;
                }
            }
            if (hour > 23 || minute > 59 || second > 59) {
                throw new BatchDataException(
                    'Invalid ' + direction + ' TIME value in Duration Track.'
                );
            }
            selectedTime = Datetime.newInstance(
                reportDate,
                Time.newInstance(hour, minute, second, 0)
            );
            if (!lastOccurrence) {
                return selectedTime;
            }
        }
        return selectedTime;
    }

    @TestVisible
    private static Integer parseDurationSeconds(String value, String fieldName, Id recordId) {
        if (String.isBlank(value)) {
            return 0;
        }

        List<String> parts = value.trim().split(':');
        if (parts.isEmpty() || parts.size() > 3) {
            throw new BatchDataException(
                'Invalid duration in ' + fieldName + ' on call log ' + recordId + ': ' + value
            );
        }

        Integer hours = 0;
        Integer minutes = 0;
        Integer seconds = 0;
        try {
            if (parts.size() == 3) {
                hours = Integer.valueOf(parts[0]);
                minutes = Integer.valueOf(parts[1]);
                seconds = Integer.valueOf(parts[2]);
            } else if (parts.size() == 2) {
                minutes = Integer.valueOf(parts[0]);
                seconds = Integer.valueOf(parts[1]);
            } else {
                seconds = Integer.valueOf(parts[0]);
            }
        } catch (Exception parseException) {
            throw new BatchDataException(
                'Invalid duration in ' + fieldName + ' on call log ' + recordId + ': ' + value
            );
        }

        if (hours < 0 || minutes < 0 || seconds < 0 ||
            seconds >= 60 || (parts.size() == 3 && minutes >= 60)) {
            throw new BatchDataException(
                'Invalid duration in ' + fieldName + ' on call log ' + recordId + ': ' + value
            );
        }
        return hours * 3600 + minutes * 60 + seconds;
    }

    @TestVisible
    private static Integer countOutEntries(String durationTrack) {
        if (String.isBlank(durationTrack)) {
            return 0;
        }
        Matcher matcher = Pattern.compile('(?i)\\bOUT\\b').matcher(durationTrack);
        Integer count = 0;
        while (matcher.find()) {
            count++;
        }
        return count;
    }

    @TestVisible
    private static String formatDurationSeconds(Integer durationSeconds) {
        if (durationSeconds == null || durationSeconds < 0) {
            throw new BatchDataException('Duration must be a non-negative number of seconds.');
        }
        Integer hours = durationSeconds / 3600;
        Integer remainder = durationSeconds - hours * 3600;
        Integer minutes = remainder / 60;
        Integer seconds = remainder - minutes * 60;
        return String.valueOf(hours) + ':' + twoDigits(minutes) + ':' + twoDigits(seconds);
    }

    private static String twoDigits(Integer value) {
        return value < 10 ? '0' + String.valueOf(value) : String.valueOf(value);
    }

    private static Time toTime(Datetime value) {
        return value == null
            ? null
            : Time.newInstance(value.hour(), value.minute(), value.second(), 0);
    }

    private static void keepEarliest(DailyTotals totals, Datetime candidate) {
        if (totals.firstLogin == null || candidate < totals.firstLogin) {
            totals.firstLogin = candidate;
        }
    }

    private static void keepLatestOfflineLogout(DailyTotals totals, Datetime candidate) {
        if (totals.offlineLogout == null || candidate > totals.offlineLogout) {
            totals.offlineLogout = candidate;
        }
    }

    private static void keepLatestOnlineLogout(DailyTotals totals, Datetime candidate) {
        if (totals.onlineLogout == null || candidate > totals.onlineLogout) {
            totals.onlineLogout = candidate;
        }
    }

    private static String buildKey(Id agentId, Date reportDate) {
        return String.valueOf(agentId) + '|' + String.valueOf(reportDate);
    }

    private static String buildReportName(String agentName, Date reportDate) {
        String name = String.valueOf(reportDate) + ' - ' + agentName;
        return name.length() > 80 ? name.substring(0, 80) : name;
    }
}