package com.classschedule.dto;

public class NotificationScheduleRequest {

    private Long userId;
    private Long courseId;
    private Integer notifyMinutes;
    private String notifyContent;

    public Long getUserId() { return userId; }
    public void setUserId(Long userId) { this.userId = userId; }
    public Long getCourseId() { return courseId; }
    public void setCourseId(Long courseId) { this.courseId = courseId; }
    public Integer getNotifyMinutes() { return notifyMinutes; }
    public void setNotifyMinutes(Integer notifyMinutes) { this.notifyMinutes = notifyMinutes; }
    public String getNotifyContent() { return notifyContent; }
    public void setNotifyContent(String notifyContent) { this.notifyContent = notifyContent; }
}
