package com.classschedule.dto;

import com.classschedule.entity.Course;
import com.classschedule.entity.Semester;

import java.util.List;

public class JwcImportResult {

    /** 解析出的课程列表 */
    private List<Course> courses;

    /** 识别的学期信息 */
    private Semester semester;

    /** 教务系统类型: zhengfang / qiangzhi / qingguo */
    private String systemType;

    public List<Course> getCourses() { return courses; }
    public void setCourses(List<Course> courses) { this.courses = courses; }
    public Semester getSemester() { return semester; }
    public void setSemester(Semester semester) { this.semester = semester; }
    public String getSystemType() { return systemType; }
    public void setSystemType(String systemType) { this.systemType = systemType; }
}
